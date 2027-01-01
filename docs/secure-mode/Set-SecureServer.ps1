#Requires -RunAsAdministrator
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Server,
    [Parameter(Mandatory)][ValidatePattern('^[A-Fa-f0-9]{40}$')][string]$Thumbprint,
    [ValidateSet('operator','observer')][string]$Account='operator',
    [Security.SecureString]$Password
)
$ErrorActionPreference='Stop'
if (![Environment]::Is64BitProcess) {throw 'Use 64-bit PowerShell'}
$Server=(Resolve-Path -LiteralPath $Server).Path
if ((Split-Path $Server -Leaf) -ine 'winvnc.exe') {throw 'Select winvnc.exe from the secure build'}
if (![Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($Server)).Contains('-enroll-operator')) { throw 'This Server lacks Argon2id enrollment support' }
$cert=Get-Item "Cert:\LocalMachine\My\$Thumbprint"
if (!$cert.HasPrivateKey -or $cert.NotAfter -le (Get-Date) -or $cert.NotBefore -gt (Get-Date)) {throw 'Valid server certificate with a private key required'}
$key='HKLM:\SOFTWARE\UltraVNC\EnhancedArgon2'
if ($Account -eq 'observer' -and (!(Test-Path $key) -or !(Get-ItemProperty $key).operator)) {throw 'Enroll operator first'}
$ownsPassword = $null -eq $Password
$pw = if ($ownsPassword) { Read-Host "New $Account password (12-128 printable ASCII characters)" -AsSecureString } else { $Password }
$ptr=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($pw)
try {
    $bytes=New-Object byte[] $pw.Length
    if ($bytes.Length -lt 12 -or $bytes.Length -gt 128) {throw 'Invalid length'}
    for ($i=0;$i -lt $bytes.Length;$i++) {
        $code=[Runtime.InteropServices.Marshal]::ReadInt16($ptr,2*$i)
        if ($code -lt 33 -or $code -gt 126) {throw 'Use printable ASCII without spaces'}
        $bytes[$i]=$code
    }
    if (!(Test-Path $key)) {New-Item -Path $key -Force | Out-Null}
    $start=[Diagnostics.ProcessStartInfo]::new($Server,"-enroll-$Account")
    $start.UseShellExecute=$false
    $start.RedirectStandardInput=$true
    $p=[Diagnostics.Process]::Start($start)
    $p.StandardInput.BaseStream.Write($bytes,0,$bytes.Length)
    $p.StandardInput.Close()
    if (!$p.WaitForExit(30000) -or $p.ExitCode -ne 0 -or (Get-ItemProperty $key).$Account -notlike '$argon2id$*') {throw 'Enrollment failed. Do not restart until repaired.'}
    Set-ItemProperty $key Certificate $cert.Thumbprint
} finally {
    if ($bytes) {[Array]::Clear($bytes,0,$bytes.Length)}
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    if ($ownsPassword) { $pw.Dispose() }
}
$sha=[Security.Cryptography.SHA256]::Create()
try { 'Viewer pin: '+[BitConverter]::ToString($sha.ComputeHash($cert.RawData)).Replace('-','') }
finally { $sha.Dispose() }
Write-Host 'Restart WinVNC locally to apply this policy.'
