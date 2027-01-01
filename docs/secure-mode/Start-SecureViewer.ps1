param(
 [Parameter(Mandatory)][string]$Viewer,
 [Parameter(Mandatory)][ValidatePattern('^[A-Fa-f0-9]{64}$')][string]$Pin,
 [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9.-]*(::[0-9]{1,5})?$')][string]$Endpoint
)
$ErrorActionPreference='Stop'
if ($Endpoint -match '::([0-9]+)$' -and ([int]$Matches[1] -lt 1 -or [int]$Matches[1] -gt 65535)) { throw 'Port must be between 1 and 65535' }
$exe=(Resolve-Path -LiteralPath $Viewer).Path
if ((Split-Path $exe -Leaf) -ine 'vncviewer.exe') {throw 'Select vncviewer.exe from the secure build'}
# Reject older binaries which would ignore the required pin.
if (![Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($exe)).Contains('UVNC_REQUIRED_CERT_SHA256')) { throw 'This Viewer lacks required certificate pin support' }
$start=[Diagnostics.ProcessStartInfo]::new($exe,$Endpoint)
$start.UseShellExecute=$false
$start.WorkingDirectory=Split-Path -LiteralPath $exe
$start.EnvironmentVariables['UVNC_REQUIRED_CERT_SHA256']=$Pin
[Diagnostics.Process]::Start($start) | Out-Null
