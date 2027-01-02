param([string]$ScriptFile)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
. $ScriptFile -Mode Automatic -TraditionalChinese
foreach ($channelName in 'Stable','Beta') {
    $form = New-UpdateForm $true $channelName
    try {
        if (!$form.Controls['Daily'].Checked -or $form.Controls['Channel'].SelectedIndex -ne [int]($channelName -eq 'Beta')) { throw 'Settings mismatch' }
    } finally { $form.Dispose() }
}
$script:state = @{}
function Get-UpdateSetting($Name) { $script:state[$Name] }
function Set-UpdateSetting($Name,$Type,$Value) { $script:state[$Name]=$Value }
function Invoke-RestMethod {
    $script:requests++
    foreach ($rev in 4,5) {
        $tag="v1.8.4.8-$rev"
        $file="UltraVNC-1.8.4.8-$rev-x64-zh-TW-Enhanced-Setup.exe"
        [pscustomobject]@{tag_name=$tag;draft=$false;prerelease=($rev -eq 5);assets=@(
            [pscustomobject]@{name=$file;size=100;state='uploaded';digest=('sha256:'+('a'*64));browser_download_url="$repoUrl/releases/download/$tag/$file"}
        )}
    }
}
function Show-UpdateMessage($Text,$Buttons,$Icon) { $script:notice=$Text; return 'No' }
function Start-VerifiedSetup { throw 'Unexpected install' }
$script:requests=0
$script:notice=''
Invoke-ForkUpdate
if ($script:notice -notmatch '1\.8\.4\.8-4' -or $script:requests -ne 1) { throw "Stable failed $script:notice" }
$script:state.Channel='Beta'
Invoke-ForkUpdate
if ($script:notice -notmatch '1\.8\.4\.8-5.*Beta' -or $script:requests -ne 2) { throw 'Beta failed' }
Invoke-ForkUpdate
if ($script:requests -ne 2) { throw 'Daily throttle failed' }
$script:state.Channel='Stable'
$Mode='Check'
Invoke-ForkUpdate
if ($script:notice -notmatch '1\.8\.4\.8-4' -or $script:requests -ne 3) { throw 'Manual channel failed' }
