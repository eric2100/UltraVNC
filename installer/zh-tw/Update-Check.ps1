param(
    [ValidateSet('Check', 'Automatic', 'Settings')]
    [string]$Mode = 'Check',
    [switch]$TraditionalChinese
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$env:PSModulePath = [IO.Path]::Combine($PSHOME, 'Modules')
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$installedTag = 'v1.8.4.8-dev-3'
$repoUrl = 'https://github.com/eric2100/UltraVNC'
$releaseApi = 'https://api.github.com/repos/eric2100/UltraVNC/releases?per_page=100'
$settingsKey = 'HKCU:\Software\UltraVNC\TraditionalChineseUpdate'
$messages = if ($TraditionalChinese) {
    @{
        Title = 'UltraVNC 繁中加強版更新'
        Settings = '每日自動檢查更新'
        Stable = '只更新正式版（建議）'
        Beta = '正式版及 Beta 測試版'
        Save = '儲存'
        Cancel = '取消'
        Hint = 'Server 與 Viewer 共用設定。Beta 可能不穩定，切回正式版不會降版。'
        Latest = '目前版本 {0} 已是最新可用的繁中加強版。'
        Available = '已發布 {0}（目前是 {1}）。{2}{2}要下載並開啟安裝程式嗎？選「否」可延至下次每日檢查。若選擇遠端更新，服務重啟時 VNC 會暫時中斷。'
        Failed = '更新檢查或下載失敗。請稍後重試。'
    }
} else {
    @{
        Title = 'UltraVNC Traditional Chinese Edition Update'
        Settings = 'Check automatically once a day'
        Stable = 'Stable releases only (recommended)'
        Beta = 'Stable and Beta releases'
        Save = 'Save'
        Cancel = 'Cancel'
        Hint = 'Shared by Server and Viewer. Beta builds may be unstable. Switching back does not downgrade.'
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
    param($Releases, [string]$InstalledTag, [ValidateSet('Stable','Beta')][string]$Channel = 'Stable')

    $installed = Get-ForkVersion $InstalledTag
    if (-not $installed) { throw 'Invalid installed release tag.' }
    $candidates = foreach ($release in $Releases) {
        if (-not $release -or $release.draft) { continue }
        $version = Get-ForkVersion $release.tag_name
        if (-not $version) { continue }
        $preview = (-not $version.Stable) -or ($release.PSObject.Properties['prerelease'] -and $release.prerelease)
        if ($preview -and $Channel -ne 'Beta') { continue }
        # Earlier 1.8.4.8 previews omitted -dev. Never offer them as stable upgrades.
        if ($preview -and $release.tag_name -cmatch '\Av1\.8\.4\.8-[123]\z') { $version.Stable = $false }
        if ($version.Base -lt $installed.Base -or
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
                Preview = $preview; Tag = $release.tag_name; Base = $version.Base; Stable = $version.Stable; Revision = $version.Revision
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

function New-UpdateForm {
    param([bool]$Enabled, [string]$Channel)
    $form = New-Object Windows.Forms.Form
    $form.Text = $messages.Title
    $form.StartPosition = 'CenterScreen'
    $form.FormBorderStyle = 'FixedDialog'
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.ClientSize = New-Object Drawing.Size(440,206)
    $auto = New-Object Windows.Forms.CheckBox
    $auto.Name = 'Daily'
    $auto.Text = $messages.Settings
    $auto.Checked = $Enabled
    $auto.SetBounds(18,14,402,26)
    $list = New-Object Windows.Forms.ComboBox
    $list.Name = 'Channel'
    $list.AccessibleName = 'Update channel'
    $list.DropDownStyle = 'DropDownList'
    $list.Items.AddRange([object[]]@($messages.Stable,$messages.Beta))
    $list.SelectedIndex = [int]($Channel -eq 'Beta')
    $list.SetBounds(18,52,402,28)
    $hint = New-Object Windows.Forms.Label
    $hint.Text = $messages.Hint
    $hint.SetBounds(18,92,402,60)
    $ok = New-Object Windows.Forms.Button
    $ok.Text = $messages.Save
    $ok.DialogResult = 'OK'
    $ok.SetBounds(214,160,98,30)
    $cancel = New-Object Windows.Forms.Button
    $cancel.Text = $messages.Cancel
    $cancel.DialogResult = 'Cancel'
    $cancel.SetBounds(322,160,98,30)
    $form.Controls.AddRange([Windows.Forms.Control[]]@($auto,$list,$hint,$ok,$cancel))
    $form.AcceptButton = $ok
    $form.CancelButton = $cancel
    return $form
}

function Invoke-ForkUpdate {
    if ([Security.Principal.WindowsIdentity]::GetCurrent().IsSystem -or
        [Diagnostics.Process]::GetCurrentProcess().SessionId -eq 0) { return }
    Add-Type -AssemblyName System.Windows.Forms
    $automaticEnabled = (Get-UpdateSetting Automatic) -ne 0
    $channel = if ((Get-UpdateSetting Channel) -eq 'Beta') { 'Beta' } else { 'Stable' }
    if ($Mode -eq 'Settings') {
        $form = New-UpdateForm $automaticEnabled $channel
        try {
            if ($form.ShowDialog() -eq 'OK') {
                $next = if ($form.Controls['Channel'].SelectedIndex -eq 1) { 'Beta' } else { 'Stable' }
                Set-UpdateSetting Channel String $next
                Set-UpdateSetting Automatic DWord ([int]$form.Controls['Daily'].Checked)
            }
        } finally { $form.Dispose() }
        return
    }

    $mutex = [Threading.Mutex]::new($false, 'Local\UltraVNC-TraditionalChineseUpdate')
    $locked = $false
    $choice = $null
    try {
        try { $locked = $mutex.WaitOne(0) }
        catch [Threading.AbandonedMutexException] { $locked = $true }
        if (-not $locked) { return }
        $checkKey = "LastCheck$channel"
        $attemptKey = "LastAttempt$channel"
        if ($Mode -eq 'Automatic') {
            if (-not (Test-UpdateDue $automaticEnabled (Get-UpdateSetting $checkKey) (Get-UpdateSetting $attemptKey) ([datetime]::UtcNow.Ticks))) { return }
        }
        Set-UpdateSetting $attemptKey QWord ([datetime]::UtcNow.Ticks)

        $headers = @{ Accept = 'application/vnd.github+json'; 'User-Agent' = 'UltraVNC-zh-TW-Updater' }
        $releases = Invoke-RestMethod -Uri $releaseApi -UseBasicParsing -MaximumRedirection 0 -TimeoutSec 20 -Headers $headers
        $update = Find-ForkUpdate $releases $installedTag $channel
        Set-UpdateSetting $checkKey QWord ([datetime]::UtcNow.Ticks)
        if (-not $update) {
            if ($Mode -eq 'Check') { $null = Show-UpdateMessage ($messages.Latest -f $installedTag) }
            return
        }
        # Declining defers until the next daily check. Manual checks always work.
        $label = if ($update.Preview) { "$($update.Tag) [Beta]" } else { $update.Tag }
        $choice = Show-UpdateMessage ($messages.Available -f $label, $installedTag, [Environment]::NewLine) 'YesNo' 'Question'
        if ($choice -eq 'Yes') {
            if ($update.Preview -and (Get-UpdateSetting Channel) -ne 'Beta') { return }
            Start-VerifiedSetup $update
        }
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
