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
foreach ($functionName in 'Get-ForkVersion','Find-ForkUpdate') {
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
$legacyName = 'UltraVNC-1.8.4.7-dev-x64-zh-TW-Enhanced-Setup.exe'
$buildName = $legacyName.Replace('-dev-', '-dev.2-')
$second = 'v1.8.4.7-dev.2'
$first = 'v1.8.4.7-dev.1'
$legacy = New-TestRelease $first $legacyName
$current = New-TestRelease $second $buildName
if ((Find-ForkUpdate $legacy 'v1.8.4.6-dev.5').Name -cne $legacyName) { throw 'Legacy download missing' }
if ((Find-ForkUpdate $current $first).Name -cne $buildName) { throw 'Revisioned download missing' }
if ((Find-ForkUpdate $current $second) -or (Find-ForkUpdate $legacy $second)) { throw 'Same or older release offered' }
$both = New-TestRelease $second @($legacyName, $buildName)
if ((Find-ForkUpdate $both $first).Name -cne $buildName) { throw 'Expected revisioned asset first' }
$both.assets[1].digest = 'invalid'
if (Find-ForkUpdate $both $first) { throw 'Invalid current file fell back to legacy name' }
if (Find-ForkUpdate (New-TestRelease $second @($buildName, $buildName)) $first) { throw 'Duplicate assets accepted' }
foreach ($invalid in $buildName.Replace('dev.2','dev.1'), $buildName.Replace('dev.2','dev.02'),
         $buildName.Replace('dev.2','dev.20'), $buildName.Replace('x64','x86'), ($buildName + '.zip'),
         $buildName.ToLowerInvariant()) {
    if (Find-ForkUpdate (New-TestRelease $second $invalid) $first) { throw "Accepted mismatched file $invalid" }
}
foreach ($invalidTag in 'v1.8.4.7-dev.02','v1.08.4.7-dev.2','v1.8.4.7-dev.2-beta') {
    if (Find-ForkUpdate (New-TestRelease $invalidTag $buildName) $first) { throw "Accepted tag $invalidTag" }
}
$current.assets[0].browser_download_url = $current.assets[0].browser_download_url.Replace($second,$first)
if (Find-ForkUpdate $current $first) { throw 'Download from the wrong tag accepted' }
$ninth = New-TestRelease 'v1.8.4.7-dev.9' $buildName.Replace('dev.2','dev.9')
$tenth = New-TestRelease 'v1.8.4.7-dev.10' $buildName.Replace('dev.2','dev.10')
if ((Find-ForkUpdate @($ninth, $tenth) $first).Tag -cne $tenth.tag_name) { throw 'Numeric revision sort failed' }
Write-Host 'PASS versioned and legacy installer names, tag binding, revision order and invalid asset rejection'
