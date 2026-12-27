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
