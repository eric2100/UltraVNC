param(
    [ValidateSet('Check', 'Automatic', 'Settings')]
    [string]$Mode = 'Check',
    [switch]$TraditionalChinese
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$env:PSModulePath = [IO.Path]::Combine($PSHOME, 'Modules')
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$installedTag = 'v1.8.4.8-2'
$repoUrl = 'https://github.com/eric2100/UltraVNC'
$releaseApi = 'https://api.github.com/repos/eric2100/UltraVNC/releases?per_page=100'
$settingsKey = 'HKCU:\Software\UltraVNC\TraditionalChineseUpdate'
$messages = if ($TraditionalChinese) {
    @{
        Title = 'UltraVNC 繁中加強版更新'
        Settings = "目前每日自動檢查更新：{0}。{1}{1}要啟用自動檢查嗎？{1}選「否」即可停用。"
        Enabled = '已啟用'
        Disabled = '已停用'
        Latest = '目前版本 {0} 已是最新可用的繁中加強版。'
        Available = '已發布 {0}（目前是 {1}）。{2}{2}要下載並開啟安裝程式嗎？選「否」可延至下次每日檢查。若選擇遠端更新，服務重啟時 VNC 會暫時中斷。'
        Failed = '更新檢查或下載失敗。請稍後重試。'
    }
} else {
    @{
        Title = 'UltraVNC Traditional Chinese Edition Update'
        Settings = 'Daily update checks: {0}.{1}{1}Enable automatic checks?{1}Choose No to disable them.'
        Enabled = 'enabled'
        Disabled = 'disabled'
        Latest = 'Version {0} is the newest available build of this edition.'
        Available = 'Version {0} is available (installed: {1}).{2}{2}Download and open Setup? Choose No to defer until the next daily check. A remote update briefly disconnects VNC while the service restarts.'
        Failed = 'The update check or download failed. Try again later.'
    }
}

function Get-ForkVersion {
    param([string]$Tag)

    if ($Tag -cmatch '\Av(?<base>[0-9]{1,5}(\.[0-9]{1,5}){3})(?<dev>-dev)?-(?<revision>[1-9][0-9]{0,8})\z') {
        $base = [version]$Matches.base
        if ($base.ToString() -cne $Matches.base) { return }
        [pscustomobject]@{ Base = $base; Stable = -not $Matches.ContainsKey('dev'); Revision = [int]$Matches.revision }
    }
}

function Find-ForkUpdate {
    param($Releases, [string]$InstalledTag)

    $installed = Get-ForkVersion $InstalledTag
    if (-not $installed) { throw 'Invalid installed release tag.' }
    $candidates = foreach ($release in $Releases) {
        if (-not $release -or $release.draft -or ($release.PSObject.Properties['prerelease'] -and $release.prerelease)) { continue }
        $version = Get-ForkVersion $release.tag_name
        if (-not $version -or $version.Base -lt $installed.Base -or
            ($version.Base -eq $installed.Base -and ($version.Stable -lt $installed.Stable -or
                ($version.Stable -eq $installed.Stable -and $version.Revision -le $installed.Revision)))) { continue }

        # Match the full canonical tag; never select obsolete dot-suffix releases.
        $assetName = "UltraVNC-$($release.tag_name.Substring(1))-x64-zh-TW-Enhanced-Setup.exe"
        $matchesByName = @($release.assets | Where-Object {
            $_ -and [string]::Equals($_.name, $assetName, [StringComparison]::Ordinal)
        })
        if ($matchesByName.Count -ne 1) { continue }
        $asset = $matchesByName[0]
        $download = "$repoUrl/releases/download/$($release.tag_name)/$assetName"
        if ($asset.state -ceq 'uploaded' -and
            [string]::Equals($asset.browser_download_url, $download, [StringComparison]::Ordinal) -and
            $asset.size -gt 0 -and $asset.size -le 128MB -and
            $asset.PSObject.Properties['digest'] -and $asset.digest -cmatch '\Asha256:[a-fA-F0-9]{64}\z') {
            [pscustomobject]@{
                Tag = $release.tag_name; Base = $version.Base; Stable = $version.Stable; Revision = $version.Revision
                Name = $assetName; Url = $download; Size = [long]$asset.size; Hash = $asset.digest.Substring(7)
            }
        }
    }
    $candidates | Sort-Object Base, Stable, Revision -Descending | Select-Object -First 1
}

function Save-ForkAsset {
    param($Update, [string]$Destination)

    $uri = [uri]$Update.Url
    for ($redirect = 0; $redirect -le 4; $redirect++) {
        if ($uri.Scheme -cne 'https' -or -not $uri.IsDefaultPort -or $uri.UserInfo -or
            $uri.Host -notin @('github.com', 'release-assets.githubusercontent.com', 'objects.githubusercontent.com')) {
            throw 'Unexpected GitHub asset download host.'
        }
        $request = [Net.HttpWebRequest]::Create($uri)
        $request.AllowAutoRedirect = $false
        $request.UserAgent = 'UltraVNC-zh-TW-Updater'
        $request.Timeout = 20000
        $request.ReadWriteTimeout = 20000
        $response = $request.GetResponse()
        try {
            if ([int]$response.StatusCode -in @(301, 302, 303, 307, 308)) {
                $uri = [uri]::new($uri, $response.Headers['Location'])
                continue
            }
            if ($response.StatusCode -ne [Net.HttpStatusCode]::OK -or
                ($response.ContentLength -ge 0 -and $response.ContentLength -ne $Update.Size)) {
                throw 'Unexpected update download response.'
            }
            $output = [IO.File]::Open($Destination, 'CreateNew', 'Write', 'None')
            try {
                $inputStream = $response.GetResponseStream()
                $buffer = [byte[]]::new(65536)
                $received = 0L
                while (($read = $inputStream.Read($buffer, 0, $buffer.Length)) -gt 0) {
                    $received += $read
                    if ($received -gt $Update.Size) { throw 'Update download exceeded the published size.' }
                    $output.Write($buffer, 0, $read)
                }
                if ($received -ne $Update.Size) { throw 'Update download is incomplete.' }
            } finally {
                $output.Dispose()
            }
            return
        } finally {
            $response.Dispose()
        }
    }
    throw 'Too many GitHub asset download redirects.'
}

function Start-VerifiedSetup {
    param($Update)

    $work = Join-Path ([IO.Path]::GetTempPath()) ('UltraVNC-Update-' + [guid]::NewGuid().ToString('N'))
    $null = [IO.Directory]::CreateDirectory($work)
    $file = Join-Path $work $Update.Name
    try {
        Save-ForkAsset $Update $file
        # Prevent modifications between verification and execution.
        $stream = [IO.File]::Open($file, 'Open', 'Read', 'Read')
        try {
            $sha = [Security.Cryptography.SHA256]::Create()
            try { $actual = [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '') }
            finally { $sha.Dispose() }
            if ($actual -ne $Update.Hash) { throw 'GitHub asset SHA-256 mismatch.' }

            $arguments = @('/UPDATESOURCE=github')
            if ($TraditionalChinese) { $arguments += '/LANG=zhtw' } else { $arguments += '/LANG=en' }
            $null = Start-Process -FilePath $file -ArgumentList $arguments -Verb RunAs -Wait
        } finally {
            $stream.Dispose()
        }
    } finally {
        if ([IO.File]::Exists($file)) { [IO.File]::Delete($file) }
        [IO.Directory]::Delete($work)
    }
}

function Show-UpdateMessage {
    param([string]$Text, [Windows.Forms.MessageBoxButtons]$Buttons = 'OK',
        [Windows.Forms.MessageBoxIcon]$Icon = 'Information')

    [Windows.Forms.MessageBox]::Show($Text, $messages.Title, $Buttons, $Icon)
}

function Get-UpdateSetting {
    param([string]$Name)

    $settings = Get-ItemProperty -LiteralPath $settingsKey -ErrorAction SilentlyContinue
    if ($null -eq $settings) { return }
    $property = $settings.PSObject.Properties[$Name]
    if ($null -ne $property) { $property.Value }
}

function Set-UpdateSetting {
    param([string]$Name, [string]$Type, $Value)

    if (-not (Test-Path -LiteralPath $settingsKey)) { $null = New-Item -Path $settingsKey -Force }
    $null = New-ItemProperty -LiteralPath $settingsKey -Name $Name -PropertyType $Type -Value $Value -Force
}

function Test-UpdateDue {
    param([bool]$Enabled, [long]$LastCheck, [long]$LastAttempt, [long]$Now)
    if (-not $Enabled) { return $false }
    if ($LastCheck -le $Now -and $LastCheck -gt ($Now - [timespan]::TicksPerDay)) { return $false }
    if ($LastAttempt -le $Now -and $LastAttempt -gt ($Now - [timespan]::FromMinutes(30).Ticks)) { return $false }
    return $true
}

function Invoke-ForkUpdate {
    if ([Security.Principal.WindowsIdentity]::GetCurrent().IsSystem -or
        [Diagnostics.Process]::GetCurrentProcess().SessionId -eq 0) { return }
    Add-Type -AssemblyName System.Windows.Forms
    $automaticEnabled = (Get-UpdateSetting Automatic) -ne 0
    if ($Mode -eq 'Settings') {
        $state = if ($automaticEnabled) { $messages.Enabled } else { $messages.Disabled }
        $choice = Show-UpdateMessage ($messages.Settings -f $state, [Environment]::NewLine) 'YesNoCancel' 'Question'
        if ($choice -in @('Yes', 'No')) { Set-UpdateSetting Automatic DWord ([int]($choice -eq 'Yes')) }
        return
    }

    $mutex = [Threading.Mutex]::new($false, 'Local\UltraVNC-TraditionalChineseUpdate')
    $locked = $false
    $choice = $null
    try {
        try { $locked = $mutex.WaitOne(0) }
        catch [Threading.AbandonedMutexException] { $locked = $true }
        if (-not $locked) { return }
        if ($Mode -eq 'Automatic') {
            if (-not (Test-UpdateDue $automaticEnabled (Get-UpdateSetting LastCheck) (Get-UpdateSetting LastAttempt) ([datetime]::UtcNow.Ticks))) { return }
        }
        Set-UpdateSetting LastAttempt QWord ([datetime]::UtcNow.Ticks)

        $headers = @{ Accept = 'application/vnd.github+json'; 'User-Agent' = 'UltraVNC-zh-TW-Updater' }
        $releases = Invoke-RestMethod -Uri $releaseApi -UseBasicParsing -MaximumRedirection 0 -TimeoutSec 20 -Headers $headers
        $update = Find-ForkUpdate $releases $installedTag
        Set-UpdateSetting LastCheck QWord ([datetime]::UtcNow.Ticks)
        if (-not $update) {
            if ($Mode -eq 'Check') { $null = Show-UpdateMessage ($messages.Latest -f $installedTag) }
            return
        }
        # Declining defers until the next daily check. Manual checks always work.
        $choice = Show-UpdateMessage ($messages.Available -f $update.Tag, $installedTag, [Environment]::NewLine) 'YesNo' 'Question'
        if ($choice -eq 'Yes') { Start-VerifiedSetup $update }
    } catch {
        [Diagnostics.Trace]::WriteLine($_.Exception.Message)
        if ($Mode -eq 'Check' -or $choice -eq 'Yes') {
            $null = Show-UpdateMessage $messages.Failed 'OK' 'Warning'
        }
    } finally {
        if ($locked) { $mutex.ReleaseMutex() }
        $mutex.Dispose()
    }
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-ForkUpdate }
