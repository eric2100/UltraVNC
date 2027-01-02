$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$scriptPath=Join-Path $PSScriptRoot '../installer/zh-tw/Remote-Update.ps1'
$ast=[Management.Automation.Language.Parser]::ParseFile($scriptPath,[ref]$null,[ref]$null)
foreach ($item in $ast.FindAll({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'Install-RemoteUpdate','Confirm-UpdateService'},$true)) { . ($item.Extent.Text | ForEach-Object { [scriptblock]::Create($_) }) }
function Set-UpdatePhase {}
function Get-ConfiguredRfbPort {5900}
function Get-UpdateListenerPorts { $script:checks++; if ($script:checks -ne 3) {5900} }
function Stop-UpdateService { $svc.Status='Stopped' }
function Start-Sleep {}
function Read-UpdateManifest { [pscustomobject]@{Path='dummy.txt';Hash=(Get-FileHash "$root/assets/payload/dummy.txt").Hash} }
foreach($simulateFailure in $false,$true) {
 $root=Join-Path ([IO.Path]::GetTempPath()) ('uvnc-test-'+[guid]::NewGuid().ToString('N'))
 $script:checks=0
 $svc=[pscustomobject]@{Status='Running'; Starts=0}
 $svc|Add-Member ScriptMethod Start {$this.Starts++; $this.Status='Running'}
 $svc|Add-Member ScriptMethod WaitForStatus {}
 $svc|Add-Member ScriptMethod Refresh {if ($simulateFailure -and $this.Starts -eq 1) {$this.Status='Stopped'}}
 New-Item "$root/assets/payload","$root/install","$root/backup" -ItemType Directory -Force|Out-Null
 Set-Content "$root/install/dummy.txt" old
 Set-Content "$root/assets/payload/dummy.txt" new
 $failed=$false
 try {Install-RemoteUpdate ([pscustomobject]@{Service=$svc;Directory="$root/install"}) "$root/backup" "$root/assets"}catch{if(!$simulateFailure -or $_.Exception.Message -notlike '*UltraVNC*'){throw};$failed=$true}
 $expected=if($simulateFailure){'old'}else{'new'}
 if($failed -ne $simulateFailure -or (Get-Content "$root/install/dummy.txt") -ne $expected -or $svc.Status -ne 'Running' -or $script:checks -lt 8){throw "invalid result ($script:checks)"}
 Write-Host "PASS rollback=$simulateFailure checks=$script:checks"
}

# Test only the two pure selector functions. No API calls or updater execution.
$selectorPath = Join-Path $PSScriptRoot '../installer/zh-tw/Update-Check.ps1'
$parseErrors = $null
$selector = [Management.Automation.Language.Parser]::ParseFile($selectorPath, [ref]$null, [ref]$parseErrors)
if ($parseErrors) { throw 'Cannot parse the update checker' }
foreach ($functionName in 'Get-ForkVersion','Find-ForkUpdate','Test-UpdateDue') {
    $definitions = @($selector.FindAll({param($n)
        $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $functionName
    }, $true))
    if ($definitions.Count -ne 1) { throw "Missing or duplicate selector $functionName" }
    . ([scriptblock]::Create($definitions[0].Extent.Text))
}
$repoUrl = 'https://github.com/eric2100/UltraVNC'
function New-TestRelease([string]$tag, [string[]]$names) {
    [pscustomobject]@{
        tag_name = $tag
        draft = $false
        assets = @(foreach ($file in $names) {
            [pscustomobject]@{
                name = $file
                state = 'uploaded'
                size = 123
                browser_download_url = "$repoUrl/releases/download/$tag/$file"
                digest = 'sha256:' + ('a' * 64)
            }
        })
    }
}
$first = 'v1.8.4.6-dev-6'
$second = 'v1.8.4.6-dev-7'
$buildName = 'UltraVNC-1.8.4.6-dev-7-x64-zh-TW-Enhanced-Setup.exe'
$current = New-TestRelease $second $buildName
if ((Find-ForkUpdate $current $first Beta).Name -cne $buildName) { throw 'Revisioned download missing' }
if (Find-ForkUpdate $current $second Beta) { throw 'Same release offered' }
$old = New-TestRelease 'v1.8.4.7-dev.2' 'UltraVNC-1.8.4.7-dev.2-x64-zh-TW-Enhanced-Setup.exe'
if (Find-ForkUpdate $old $first Beta) { throw 'Incorrect old version numbering offered' }
$current.assets[0].digest = 'invalid'
if (Find-ForkUpdate $current $first Beta) { throw 'Invalid asset accepted' }
if (Find-ForkUpdate (New-TestRelease $second @($buildName, $buildName)) $first Beta) { throw 'Duplicate assets accepted' }
foreach ($invalid in $buildName.Replace('dev-7','dev-6'), $buildName.Replace('dev-7','dev-07'),
         $buildName.Replace('dev-7','dev-70'), $buildName.Replace('x64','x86'), ($buildName + '.zip'),
         $buildName.ToLowerInvariant()) {
    if (Find-ForkUpdate (New-TestRelease $second $invalid) $first Beta) { throw "Accepted mismatched file $invalid" }
}
foreach ($invalidTag in 'v1.8.4.6-dev-07','v1.08.4.6-dev-7','v1.8.4.6-dev-7-beta','v1.8.4.7-dev.2') {
    if (Get-ForkVersion $invalidTag) { throw "Accepted tag $invalidTag" }
}
$current = New-TestRelease $second $buildName
$current.assets[0].browser_download_url = $current.assets[0].browser_download_url.Replace($second,$first)
if (Find-ForkUpdate $current $first Beta) { throw 'Download from the wrong tag accepted' }
$ninth = New-TestRelease 'v1.8.4.6-dev-9' $buildName.Replace('dev-7','dev-9')
$tenth = New-TestRelease 'v1.8.4.6-dev-10' $buildName.Replace('dev-7','dev-10')
if ((Find-ForkUpdate @($ninth, $tenth) $first Beta).Tag -cne $tenth.tag_name) { throw 'Numeric revision sort failed' }
$stable = New-TestRelease 'v1.8.4.6-1' ($buildName.Replace('-dev-7','-1'))
if ((Find-ForkUpdate @($tenth,$stable) $first Beta).Tag -cne $stable.tag_name) { throw 'Stable edition must supersede dev' }
if (Find-ForkUpdate $tenth $stable.tag_name) { throw 'Dev downgrade offered' }
Write-Host 'PASS new fork tag, numeric revision, stable ordering, old-tag rejection, asset verification'

# Verify migration to the upstream source version and prevent downgrade.
$newSourceTag = 'v1.8.4.8-dev-3'
$newSourceName = 'UltraVNC-1.8.4.8-dev-3-x64-zh-TW-Enhanced-Setup.exe'
$newSourceRelease = New-TestRelease $newSourceTag $newSourceName
if ((Find-ForkUpdate @($tenth,$newSourceRelease) $second Beta).Tag -cne $newSourceTag) { throw 'Source-version upgrade not selected' }
if (Find-ForkUpdate @($tenth,$stable,$newSourceRelease) $newSourceTag) { throw 'Downgrade or same-version update offered' }
Write-Host 'PASS 1.8.4.6-dev-7 to 1.8.4.8-dev-3 migration and downgrade rejection'

$now = [datetime]::UtcNow.Ticks
if (!(Test-UpdateDue $true $null $null $now)) { throw 'First check' }
if (Test-UpdateDue $false 0 0 $now) { throw 'Disabled' }
if (Test-UpdateDue $true ($now-1) 0 $now) { throw 'Daily throttle' }
if (!(Test-UpdateDue $true ($now-[timespan]::TicksPerDay) 0 $now)) { throw 'Daily reminder' }
if (Test-UpdateDue $true 0 ($now-1) $now) { throw 'Failed request throttle' }
if (!(Test-UpdateDue $true 0 ($now-[timespan]::FromMinutes(30).Ticks) $now)) { throw 'Retry' }
if (!(Test-UpdateDue $true ($now+1) ($now+1) $now)) { throw 'Clock rollback' }
$newSourceRelease | Add-Member -Force -NotePropertyName prerelease -NotePropertyValue $true
if (Find-ForkUpdate $newSourceRelease $second) { throw 'Preview offered' }
Write-Host 'PASS check policy and prerelease exclusion'

if (Find-ForkUpdate $tenth $first) { throw 'Dev leaked to stable' }
if ((Find-ForkUpdate $newSourceRelease $second Beta).Tag -ne $newSourceTag) { throw 'Beta excluded' }
if ((Find-ForkUpdate @($stable,$newSourceRelease) $first Stable).Tag -ne $stable.tag_name) { throw 'Stable filtering' }
if ((Find-ForkUpdate @($stable,$newSourceRelease) $first Beta).Tag -ne $newSourceTag) { throw 'Beta ordering' }
$newSourceRelease.draft = $true
if (Find-ForkUpdate $newSourceRelease $second Beta) { throw 'Draft accepted' }
Write-Host 'PASS stable, prerelease, dev, draft and mixed channels'

# Old preview labels without -dev must not be offered as upgrades from dev-3.
foreach ($revision in 1,2,3) {
    $legacyTag = "v1.8.4.8-$revision"
    $legacy = New-TestRelease $legacyTag "UltraVNC-1.8.4.8-$revision-x64-zh-TW-Enhanced-Setup.exe"
    $legacy | Add-Member -NotePropertyName prerelease -NotePropertyValue $true
    if (Find-ForkUpdate $legacy $newSourceTag Beta) { throw 'Legacy preview downgrade offered' }
}
$next = New-TestRelease 'v1.8.4.8-dev-4' 'UltraVNC-1.8.4.8-dev-4-x64-zh-TW-Enhanced-Setup.exe'
if ((Find-ForkUpdate $next $newSourceTag Beta).Tag -ne $next.tag_name) { throw 'Next preview missing' }
if (Find-ForkUpdate $next $newSourceTag Stable) { throw 'Preview leaked into stable' }
