# Disposable GitHub-hosted Windows runner only.
param([Parameter(Mandatory)][ValidateSet('Provision','Cleanup')][string]$Phase)
$ErrorActionPreference='Stop'
if ($env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or $env:GITHUB_ACTIONS -ne 'true' -or $env:GITHUB_REPOSITORY -ne 'eric2100/UltraVNC' -or $env:RUNNER_OS -ne 'Windows') { throw 'CI only' }
$homeDir='C:\UVNCTest\server'
$binary="$homeDir\winvnc.exe"
$config="$env:ProgramData\UltraVNC\ultravnc.ini"
$serviceName='uvnc_service'
function Get-ServerService { Get-CimInstance Win32_Service -Filter "Name='$serviceName'" }
function Test-Listener {
    $listen=@([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners() | Where-Object Port -eq 5900)
    if ($listen.Where({$_.Address.ToString() -ne '127.0.0.1'}).Count) {
        Stop-Service $serviceName -ErrorAction SilentlyContinue
        throw 'Non-loopback VNC listener'
    }
    return $listen.Count -eq 1
}
if ($Phase -eq 'Cleanup') {
    $s=Get-ServerService
    if ($s -and $s.PathName.ToLowerInvariant().Contains($binary.ToLowerInvariant())) { Stop-Service $serviceName }
    return
}
if ($env:UVNC_TEST_PASSWORD -cnotmatch '^[A-Za-z0-9]{8}$') { throw 'Temporary credential required' }
if ((Get-ServerService) -or (Test-Path $config) -or (Test-Path $homeDir) -or (Test-Listener)) { throw 'Require a fresh disposable runner' }
New-Item -ItemType Directory -Force -Path $homeDir,(Split-Path $config) | Out-Null
Copy-Item candidate/winvnc.exe $binary
Copy-Item candidate/createpassword.exe "$homeDir\createpassword.exe"
Get-FileHash $binary
$ini=@"
[admin]
LoopbackOnly=1
AllowLoopback=1
AllowLoopbackWithoutAuth=0
AuthRequired=1
Secure=0
MSLogonRequired=0
UseDSMPlugin=0
EnableVeNCryptTLS=0
VeNCryptAllowLegacyAuth=1
UseIpv6=0
HTTPConnect=0
SocketConnect=1
AutoPortSelect=0
PortNumber=5900
QuerySetting=2
InputsEnabled=1
FileTransferEnabled=1
FTUserImpersonation=1
FileTransferRoot=C:\UV47Data
FileTransferTimeout=120
DisableTrayIcon=1
[poll]
PollFullScreen=1
EnableHook=0
EnableDriver=0
autocapt=0
MaxFPS=5
"@
[IO.File]::WriteAllText($config, ($ini -replace "\r?\n", "`r`n")+"`r`n", [Text.Encoding]::ASCII)
$pass=Start-Process -FilePath "$homeDir\createpassword.exe" -ArgumentList $env:UVNC_TEST_PASSWORD -WorkingDirectory $homeDir -PassThru
if (!$pass.WaitForExit(20000) -or $pass.ExitCode -ne 0 -or !(Select-String -Path $config -Pattern '^passwd=' -Quiet)) { throw 'Temporary credential provisioning failed' }
$proc=Start-Process -FilePath $binary -ArgumentList '-install' -WorkingDirectory $homeDir -PassThru
if (!$proc.WaitForExit(30000) -or !(Get-ServerService)) { throw 'Service registration failed' }
Start-Service $serviceName
$until=[datetime]::UtcNow.AddSeconds(65)
while (!(Test-Listener)) {
    if ([datetime]::UtcNow -gt $until) { throw 'Loopback listener unavailable' }
    Start-Sleep -Milliseconds 350
}
$s=Get-ServerService
if ($s.State -ne 'Running' -or !$s.PathName.ToLowerInvariant().Contains($binary.ToLowerInvariant())) { throw 'Wrong WinVNC service' }
Write-Host "PASS exact WinVNC binary PID=$($s.ProcessId), listening loopback only"
