param(
    [switch]$Apply,
    [ValidatePattern('^UltraVNC-RemoteUpdate-[0-9a-f]{32}$')]
    [string]$Observe
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
# Both Setup and Task Scheduler can run without a console. The job and
# phase markers use ASCII, so no console code-page change is necessary.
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

function Set-UpdatePhase {
    param([string]$Phase)

    # A phase uses its own empty file, so readers cannot see a partial status.
    try { [IO.File]::WriteAllText((Join-Path $PSScriptRoot "$Phase.state"), '') }
    catch { Write-Warning "無法記錄遠端更新進度：$_" }
}

if ($Observe) {
    $jobDir = Join-Path $programData $Observe
    $lastPhase = ''
    $watch = [Diagnostics.Stopwatch]::StartNew()
    while ($watch.Elapsed.TotalMinutes -lt 5) {
        foreach ($phase in @('READY', 'FAILED', 'STARTING', 'INSTALLING', 'STOPPING', 'STAGING', 'QUEUED')) {
            if (Test-Path -LiteralPath (Join-Path $jobDir "$phase.state")) {
                if ($phase -ne $lastPhase) { Write-Output "UVNC_PHASE=$phase" }
                $lastPhase = $phase
                break
            }
        }
        if ($lastPhase -eq 'READY') { exit 0 }
        if ($lastPhase -eq 'FAILED') { exit 2 }
        Start-Sleep -Milliseconds 400
    }
    exit 3
}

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
    # Permit migration only from the two previously misnumbered editions, never from an arbitrary newer official server.
    $legacyEdition = $installedVersion -eq [version]'1.8.4.7' -and $oldVersion.ProductVersion -cin @('1.8.4.7-dev.1','1.8.4.7-dev.2')
    if ($installedVersion -gt [version]'1.8.4.6' -and -not $legacyEdition) { throw '這台電腦已安裝更新的 UltraVNC 伺服器。' }

    $service = Get-Service -Name uvnc_service
    if ($service.Status -notin 'Running', 'Stopped') { throw "服務狀態為 $($service.Status)，請稍候再試。" }
    [pscustomobject]@{ Directory = Split-Path -LiteralPath $serverExe; Executable = $serverExe; Service = $service }
}

function Read-UpdateManifest {
    param([string]$Assets)

    $manifest = (Get-Content -LiteralPath (Join-Path $Assets 'payload.json') -Raw | ConvertFrom-Json)
    $paths = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in $manifest) {
        if (($entry.Path -cne 'Update-Check.ps1' -and $entry.Path -notmatch '^(languages\\)?[A-Za-z0-9_.-]+\.(exe|dll|dsm)$') -or
            -not $paths.Add($entry.Path)) {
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
        [IO.File]::WriteAllText((Join-Path $stage 'QUEUED.state'), '')
        Start-ScheduledTask -InputObject $task
        Write-Output "UVNC_JOB=$taskName"
    } catch {
        if ($registered) { Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue }
        Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
        throw
    }
}

function Stop-UpdateService {
    param([ServiceProcess.ServiceController]$Service)

    $Service.Refresh()
    if ($Service.Status -notin 'Stopped', 'StopPending') { Stop-Service -InputObject $Service -NoWait }
    $Service.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(45))
}

function Get-UpdateListenerPorts {
    param($Target)

    if (-not (Get-Command Get-NetTCPConnection -ErrorAction SilentlyContinue)) { return }
    $name = $Target.Service.ServiceName
    $serviceInfo = Get-CimInstance Win32_Service -Filter "Name='$name'"
    if (-not $serviceInfo -or -not $serviceInfo.ProcessId) { return }

    $serverPid = $serviceInfo.ProcessId
    $ids = @(Get-CimInstance Win32_Process -Filter "ProcessId=$serverPid OR ParentProcessId=$serverPid" |
        Where-Object ExecutablePath -eq $Target.Executable | Select-Object -ExpandProperty ProcessId)
    if ($ids.Count -gt 0) {
        Get-NetTCPConnection -State Listen -OwningProcess $ids -ErrorAction SilentlyContinue |
            Select-Object -ExpandProperty LocalPort -Unique
    }
}

function Get-ConfiguredRfbPort {
    param($Target)

    if (-not (Get-Command Get-NetTCPConnection -ErrorAction SilentlyContinue)) { return }
    $legacyIni = Join-Path $Target.Directory 'ultravnc.ini'
    $ini = Join-Path $programData 'UltraVNC\ultravnc.ini'
    if ((Test-Path -LiteralPath (Join-Path $Target.Directory 'ultravnc.portable')) -or
        -not (Test-Path -LiteralPath $ini)) { $ini = $legacyIni }
    if (-not (Test-Path -LiteralPath $ini -PathType Leaf)) { return }

    $values = @{}
    $section = ''
    foreach ($line in [IO.File]::ReadLines($ini)) {
        if ($line -match '^\s*\[([^\]]+)\]') { $section = $Matches[1] }
        elseif ($section -eq 'admin' -and $line -match '^\s*(SocketConnect|AutoPortSelect|PortNumber)\s*=\s*([0-9]{1,5})') {
            $values[$Matches[1]] = [int]$Matches[2]
        }
    }
    if ($values['SocketConnect'] -eq 1 -and $values['AutoPortSelect'] -eq 0 -and
        $values['PortNumber'] -gt 0 -and $values['PortNumber'] -le 65535) { $values['PortNumber'] }
}

function Confirm-UpdateService {
    param($Target, [int[]]$ExpectedPorts)

    $Target.Service.WaitForStatus('Running', [TimeSpan]::FromSeconds(30))
    $stable = 0
    $watch = [Diagnostics.Stopwatch]::StartNew()
    do {
        $Target.Service.Refresh()
        if ($Target.Service.Status -ne 'Running') { throw 'UltraVNC 啟動後已停止。' }
        $ports = @(if ($ExpectedPorts.Count) { Get-UpdateListenerPorts $Target })
        $missing = @($ExpectedPorts | Where-Object { $_ -notin $ports })
        if ($missing.Count -eq 0) { $stable++ } else { $stable = 0 }
        if ($stable -ge 5) {
            Write-Host "已確認 TCP 監聽連接埠：$($ExpectedPorts -join ', ')"
            return
        }
        Start-Sleep -Seconds 1
    } while ($watch.Elapsed.TotalSeconds -lt 45)
    throw "UltraVNC 服務已啟動，但應使用的 TCP 連接埠未開放：$($missing -join ', ')"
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
    $expectedPorts = @(Get-UpdateListenerPorts $target)
    if ($expectedPorts.Count -gt 0) { Write-Host "更新前的 TCP 監聽連接埠：$($expectedPorts -join ', ')" }
    $configuredPort = Get-ConfiguredRfbPort $target
    if ($configuredPort -and $configuredPort -notin $expectedPorts) {
        $expectedPorts += $configuredPort
        Write-Host "更新後也會確認設定檔指定的 VNC 連接埠：$configuredPort"
    }
    Set-UpdatePhase STAGING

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

        Set-UpdatePhase STOPPING
        Write-Host '更新檔已驗證，正在停止 UltraVNC 服務。'
        $restartService = $true
        Stop-UpdateService $service

        Set-UpdatePhase INSTALLING
        foreach ($entry in $manifest) {
            $destination = Join-Path $installDir $entry.Path
            $original = Join-Path $backup $entry.Path
            $prepared = Join-Path $incoming $entry.Path
            $hadOriginal = [IO.File]::Exists($destination)
            $priorHash = if ($hadOriginal) { (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash }
            $change = [pscustomobject]@{ OriginalHash = $priorHash; Path = $entry.Path; HadOriginal = $hadOriginal; Installed = $false }
            if ($hadOriginal) { [IO.File]::Move($destination, $original) }
            $changed.Add($change)
            [IO.File]::Move($prepared, $destination)
            $change.Installed = $true
            if ((Get-FileHash -LiteralPath $destination).Hash -ne $entry.Hash) { throw "安裝後檔案驗證失敗：$($entry.Path)" }
        }

        Set-UpdatePhase STARTING
        Write-Host '檔案更新完成，正在啟動 UltraVNC 服務。'
        $service.Start()
        Confirm-UpdateService $target $expectedPorts
        Write-Host "已更新至 1.8.4.6-dev-6，服務正在執行。備份：$backup"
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
                                if ((Get-FileHash -LiteralPath $destination).Hash -ne $change.OriginalHash) {
                                    throw "還原後檔案驗證失敗：$($change.Path)"
                                }
                            }
                        } catch { Write-Warning "無法還原檔案：$($change.Path)。$_" }
                    }
                } catch { Write-Warning "還原前無法停止 UltraVNC。$_" }
            }
            try {
                $service.Refresh()
                if ($service.Status -eq 'StopPending') { $service.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(30)) }
                if ($service.Status -eq 'Stopped') { $service.Start() }
                Confirm-UpdateService $target $expectedPorts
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
    $phase = 'FAILED'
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
        $null = [IO.Directory]::CreateDirectory($backup)
        Stop-Transcript | Out-Null
        Copy-Item -LiteralPath $log -Destination (Join-Path $backup 'update.log')
        $log = Join-Path $backup 'update.log'
        Start-Transcript -Path $log -Append | Out-Null
        Install-RemoteUpdate $target $backup (Join-Path $PSScriptRoot 'remote-assets')
        $phase = 'READY'
    } else {
        Start-RemoteUpdate
    }
} catch {
    Write-Host "UltraVNC 更新失敗：$_"
    throw
} finally {
    try {
        if ($Apply) {
            Stop-Transcript -ErrorAction Continue | Out-Null
            Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction Continue
            $assets = Join-Path $PSScriptRoot 'remote-assets'
            Remove-Item -LiteralPath $assets -Recurse -Force -ErrorAction Continue
            Remove-Item -LiteralPath $PSCommandPath -Force -ErrorAction Continue
            Set-UpdatePhase $phase
        }
    } finally {
        if ($locked) { $mutex.ReleaseMutex() }
        $mutex.Dispose()
    }
}
