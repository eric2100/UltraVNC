param([switch]$CheckOnly)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw '請在被控端以系統管理員身分執行 UltraVNC 安裝程式。'
}

$mutex = [Threading.Mutex]::new($false, 'Global\UltraVNC-ZhTW-RemoteUpdate')
$locked = $false
$backup = $null
$restartService = $false
$changed = [Collections.Generic.List[string]]::new()
try {
    try { $locked = $mutex.WaitOne(0) }
    catch [Threading.AbandonedMutexException] { $locked = $true }
    if (-not $locked) { throw '另一項 UltraVNC 更新正在執行。' }

    $serviceInfo = Get-CimInstance Win32_Service -Filter "Name='uvnc_service'"
    if (-not $serviceInfo -or $serviceInfo.StartMode -eq 'Disabled') {
        throw '找不到已啟用的 UltraVNC 服務（uvnc_service）。'
    }
    if ($serviceInfo.PathName -notmatch '^\s*"?(?<exe>[A-Za-z]:\\[^"]*?\\winvnc\.exe)"?(?:\s|$)') {
        throw '無法確認目前的 UltraVNC 服務執行檔路徑。'
    }

    $serverExe = $Matches.exe
    $installDir = Split-Path -LiteralPath $serverExe
    $oldVersion = [Diagnostics.FileVersionInfo]::GetVersionInfo($serverExe)
    $installedVersion = [version]::new($oldVersion.FileMajorPart, $oldVersion.FileMinorPart, $oldVersion.FileBuildPart, $oldVersion.FilePrivatePart)
    if ($installedVersion -gt [version]'1.8.4.6') { throw '這台電腦已安裝更新的 UltraVNC 伺服器。' }

    $payload = Join-Path $PSScriptRoot 'remote-assets\payload'
    $manifest = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'remote-assets\payload.json') -Raw | ConvertFrom-Json
    $files = @(foreach ($entry in $manifest) {
        if ($entry.Path -notmatch '^(languages\\)?[A-Za-z0-9_.-]+\.(exe|dll|dsm)$') { throw '更新檔案路徑無效。' }
        $source = Join-Path $payload $entry.Path
        if ((Get-FileHash -LiteralPath $source).Hash -ne $entry.Hash) { throw "更新檔案的 SHA-256 不符：$($entry.Path)" }
        $entry.Path
    })
    if ('winvnc.exe' -notin $files) { throw '更新包缺少伺服器執行檔。' }

    $service = Get-Service -Name uvnc_service
    if ($service.Status -notin 'Running', 'Stopped') { throw "服務狀態為 $($service.Status)，請稍候再試。" }
    if ($CheckOnly) {
        Write-Host "更新前檢查通過。$serverExe（$installedVersion），服務狀態：$($service.Status)"
        return
    }

    $backup = Join-Path $installDir ('update-backup-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $backup | Out-Null
    Start-Transcript -Path (Join-Path $backup 'update.log') | Out-Null
    $restartService = $true
    if ($service.Status -eq 'Running') {
        Stop-Service -InputObject $service
        $service.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(30))
    }

    foreach ($file in $files) {
        $destination = Join-Path $installDir $file
        $original = Join-Path $backup $file
        if (Test-Path -LiteralPath $destination) {
            New-Item -ItemType Directory -Force -Path (Split-Path $original) | Out-Null
            Copy-Item -LiteralPath $destination -Destination $original
        }
        New-Item -ItemType Directory -Force -Path (Split-Path $destination) | Out-Null
        $changed.Add($file)
        Copy-Item -LiteralPath (Join-Path $payload $file) -Destination $destination -Force
    }
    foreach ($entry in $manifest) {
        if ((Get-FileHash -LiteralPath (Join-Path $installDir $entry.Path)).Hash -ne $entry.Hash) {
            throw "安裝後檔案驗證失敗：$($entry.Path)"
        }
    }

    Start-Service -InputObject $service
    $service.WaitForStatus('Running', [TimeSpan]::FromSeconds(30))
    Start-Sleep -Seconds 3
    $service.Refresh()
    if ($service.Status -ne 'Running') { throw 'UltraVNC 啟動後已停止。' }
    Write-Host "已更新至 1.8.4.6，服務正在執行。備份：$backup"
}
catch {
    $updateError = $_
    if ($restartService) {
        if ($changed.Count -gt 0) {
            try {
                $service.Refresh()
                if ($service.Status -ne 'Stopped') {
                    if ($service.Status -ne 'StopPending') { Stop-Service -InputObject $service }
                    $service.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(30))
                }
                for ($index = $changed.Count - 1; $index -ge 0; $index--) {
                    $file = $changed[$index]
                    $original = Join-Path $backup $file
                    $destination = Join-Path $installDir $file
                    try {
                        if (Test-Path -LiteralPath $original) {
                            Copy-Item -LiteralPath $original -Destination $destination -Force
                        } elseif (Test-Path -LiteralPath $destination) {
                            Remove-Item -LiteralPath $destination -Force
                        }
                    } catch { Write-Warning "無法還原檔案：$file. $_" }
                }
            } catch { Write-Warning "還原前無法停止 UltraVNC。 $_" }
        }
        try {
            Start-Service -InputObject $service
            $service.WaitForStatus('Running', [TimeSpan]::FromSeconds(30))
        } catch { Write-Warning "無法重新啟動 UltraVNC。 $_" }
    }
    throw $updateError
}
finally {
    if ($backup) { Stop-Transcript -ErrorAction SilentlyContinue | Out-Null }
    if ($locked) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
