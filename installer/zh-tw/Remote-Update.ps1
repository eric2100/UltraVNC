param([switch]$Apply)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
# Use Windows PowerShell modules even if Setup inherited a PowerShell 7 environment.
$env:PSModulePath = [IO.Path]::Combine($PSHOME, 'Modules')
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw '請在被控端以系統管理員身分執行 UltraVNC 安裝程式。'
}

$programData = [Environment]::GetFolderPath('CommonApplicationData')
$taskPrefix = 'UltraVNC-RemoteUpdate-'
$powerShell = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'

function Get-UpdateTarget {
    $serviceInfo = Get-CimInstance Win32_Service -Filter "Name='uvnc_service'"
    if (-not $serviceInfo -or $serviceInfo.StartMode -eq 'Disabled') {
        throw '找不到已啟用的 UltraVNC 服務（uvnc_service）。'
    }
    if ($serviceInfo.PathName -notmatch '^\s*"?(?<exe>[A-Za-z]:\\[^"]*?\\winvnc\.exe)"?(?:\s|$)') {
        throw '無法確認目前的 UltraVNC 服務執行檔路徑。'
    }

    $serverExe = $Matches.exe
    $oldVersion = [Diagnostics.FileVersionInfo]::GetVersionInfo($serverExe)
    $installedVersion = [version]::new($oldVersion.FileMajorPart, $oldVersion.FileMinorPart, $oldVersion.FileBuildPart, $oldVersion.FilePrivatePart)
    if ($installedVersion -gt [version]'1.8.4.6') { throw '這台電腦已安裝更新的 UltraVNC 伺服器。' }

    $service = Get-Service -Name uvnc_service
    if ($service.Status -notin 'Running', 'Stopped') { throw "服務狀態為 $($service.Status)，請稍候再試。" }
    [pscustomobject]@{ Directory = Split-Path -LiteralPath $serverExe; Service = $service }
}

function Read-UpdateManifest {
    param([string]$Assets)

    $manifest = (Get-Content -LiteralPath (Join-Path $Assets 'payload.json') -Raw | ConvertFrom-Json)
    $paths = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in $manifest) {
        if ($entry.Path -notmatch '^(languages\\)?[A-Za-z0-9_.-]+\.(exe|dll|dsm)$' -or -not $paths.Add($entry.Path)) {
            throw '更新檔案路徑無效或重複。'
        }
        $source = Join-Path (Join-Path $Assets 'payload') $entry.Path
        if ((Get-FileHash -LiteralPath $source).Hash -ne $entry.Hash) { throw "更新檔案的 SHA-256 不符：$($entry.Path)" }
    }
    if (-not $paths.Contains('winvnc.exe')) { throw '更新包缺少伺服器執行檔。' }
    $manifest
}

function Start-RemoteUpdate {
    $null = Get-UpdateTarget
    $taskName = $taskPrefix + [guid]::NewGuid().ToString('N')
    $stage = Join-Path $programData $taskName
    $permissions = [Security.AccessControl.DirectorySecurity]::new()
    $permissions.SetAccessRuleProtection($true, $false)
    foreach ($sid in @('S-1-5-18', 'S-1-5-32-544')) {
        $rule = [Security.AccessControl.FileSystemAccessRule]::new(
            [Security.Principal.SecurityIdentifier]::new($sid),
            'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow')
        $permissions.AddAccessRule($rule)
    }

    # Set permissions at creation, before a SYSTEM task can see the staged files.
    $null = [IO.Directory]::CreateDirectory($stage, $permissions)
    $registered = $false
    try {
        $worker = Join-Path $stage 'Remote-Update.ps1'
        Copy-Item -LiteralPath $PSCommandPath -Destination $worker
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'remote-assets') -Destination $stage -Recurse
        $null = Read-UpdateManifest (Join-Path $stage 'remote-assets')

        $arguments = '-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "{0}" -Apply' -f $worker
        $action = New-ScheduledTaskAction -Execute $powerShell -Argument $arguments
        $system = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -LogonType ServiceAccount
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero)
        $task = Register-ScheduledTask -TaskName $taskName -Action $action -Principal $system -Settings $settings
        $registered = $true
        Start-ScheduledTask -InputObject $task
    } catch {
        if ($registered) { Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue }
        Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
        throw
    }
}

function Stop-UpdateService {
    param([ServiceProcess.ServiceController]$Service)

    $Service.Refresh()
    if ($Service.Status -notin 'Stopped', 'StopPending') { Stop-Service -InputObject $Service }
    $Service.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(30))
}

function Install-RemoteUpdate {
    param($Target, [string]$Backup, [string]$Assets)

    $service = $target.Service
    $installDir = $target.Directory
    $manifest = @(Read-UpdateManifest $Assets)
    $incoming = Join-Path $backup 'incoming'
    $payload = Join-Path $Assets 'payload'
    $changed = [Collections.Generic.List[object]]::new()
    $restartService = $false

    try {
        foreach ($entry in $manifest) {
            $destination = Join-Path $installDir $entry.Path
            $original = Join-Path $backup $entry.Path
            $prepared = Join-Path $incoming $entry.Path
            $null = [IO.Directory]::CreateDirectory((Split-Path -Parent $prepared))
            $null = [IO.Directory]::CreateDirectory((Split-Path -Parent $original))
            $null = [IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
            [IO.File]::Copy((Join-Path $payload $entry.Path), $prepared)
            if ((Get-FileHash -LiteralPath $prepared).Hash -ne $entry.Hash) { throw "更新暫存檔案驗證失敗：$($entry.Path)" }
        }

        Write-Host '更新檔已驗證，正在停止 UltraVNC 服務。'
        $restartService = $true
        Stop-UpdateService $service

        foreach ($entry in $manifest) {
            $destination = Join-Path $installDir $entry.Path
            $original = Join-Path $backup $entry.Path
            $prepared = Join-Path $incoming $entry.Path
            $hadOriginal = [IO.File]::Exists($destination)
            $change = [pscustomobject]@{ Path = $entry.Path; HadOriginal = $hadOriginal; Installed = $false }
            if ($hadOriginal) { [IO.File]::Move($destination, $original) }
            $changed.Add($change)
            [IO.File]::Move($prepared, $destination)
            $change.Installed = $true
            if ((Get-FileHash -LiteralPath $destination).Hash -ne $entry.Hash) { throw "安裝後檔案驗證失敗：$($entry.Path)" }
        }

        Write-Host '檔案更新完成，正在啟動 UltraVNC 服務。'
        Start-Service -InputObject $service
        $service.WaitForStatus('Running', [TimeSpan]::FromSeconds(30))
        Start-Sleep -Seconds 3
        $service.Refresh()
        if ($service.Status -ne 'Running') { throw 'UltraVNC 啟動後已停止。' }
        Write-Host "已更新至 1.8.4.6，服務正在執行。備份：$backup"
    } catch {
        $updateError = $_
        if ($restartService) {
            if ($changed.Count -gt 0) {
                try {
                    Stop-UpdateService $service
                    for ($index = $changed.Count - 1; $index -ge 0; $index--) {
                        $change = $changed[$index]
                        $destination = Join-Path $installDir $change.Path
                        try {
                            if ($change.Installed) {
                                [IO.File]::Move($destination, (Join-Path $incoming $change.Path))
                            }
                            if ($change.HadOriginal) {
                                [IO.File]::Move((Join-Path $backup $change.Path), $destination)
                            }
                        } catch { Write-Warning "無法還原檔案：$($change.Path)。$_" }
                    }
                } catch { Write-Warning "還原前無法停止 UltraVNC。$_" }
            }
            try {
                $service.Refresh()
                if ($service.Status -eq 'StopPending') { $service.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(30)) }
                if ($service.Status -eq 'Stopped') { Start-Service -InputObject $service }
                $service.WaitForStatus('Running', [TimeSpan]::FromSeconds(30))
                Write-Host '已重新啟動 UltraVNC 服務。'
            } catch { Write-Warning "無法重新啟動 UltraVNC。$_" }
        }
        throw $updateError
    } finally {
        if (Test-Path -LiteralPath $incoming) {
            Remove-Item -LiteralPath $incoming -Recurse -Force -ErrorAction Continue
        }
    }
}

if ($Apply) {
    $taskName = Split-Path -Leaf $PSScriptRoot
    if (-not $identity.IsSystem -or (Split-Path -Parent $PSScriptRoot) -ne $programData -or
        $taskName -notmatch '^UltraVNC-RemoteUpdate-[0-9a-f]{32}$') { throw '背景更新工作路徑或執行帳戶無效。' }
    $log = Join-Path $PSScriptRoot 'update.log'
    Start-Transcript -Path $log | Out-Null
}

$mutex = [Threading.Mutex]::new($false, 'Global\UltraVNC-ZhTW-RemoteUpdate')
$locked = $false
$backup = $null
try {
    $wait = if ($Apply) { [TimeSpan]::FromMinutes(2) } else { [TimeSpan]::Zero }
    try { $locked = $mutex.WaitOne($wait) }
    catch [Threading.AbandonedMutexException] { $locked = $true }
    if (-not $locked) { throw '另一項 UltraVNC 更新正在執行。' }

    if ($Apply) {
        $target = Get-UpdateTarget
        $backup = Join-Path $target.Directory ('update-backup-' + $taskName.Substring($taskPrefix.Length))
        Install-RemoteUpdate $target $backup (Join-Path $PSScriptRoot 'remote-assets')
    } else {
        Start-RemoteUpdate
    }
} catch {
    Write-Host "UltraVNC 更新失敗：$_"
    throw
} finally {
    try {
        if ($Apply) {
            Stop-Transcript | Out-Null
            Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction Continue
            if ($backup -and [IO.Directory]::Exists($backup)) {
                Copy-Item -LiteralPath $log -Destination (Join-Path $backup 'update.log')
                Remove-Item -LiteralPath $PSScriptRoot -Recurse -Force -ErrorAction Continue
            } else {
                # Keep the log for failures before the backup directory was available.
                $assets = Join-Path $PSScriptRoot 'remote-assets'
                Remove-Item -LiteralPath $assets -Recurse -Force -ErrorAction Continue
            }
        }
    } finally {
        if ($locked) { $mutex.ReleaseMutex() }
        $mutex.Dispose()
    }
}
