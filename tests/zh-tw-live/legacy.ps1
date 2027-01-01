$ErrorActionPreference='Stop'
if ($env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or $env:GITHUB_REPOSITORY -ne 'eric2100/UltraVNC' -or $env:LAB_ROLE -ne 'server') {throw 'Disposable lab only'}
Stop-Service uvnc_service
Rename-Item 'HKLM:\SOFTWARE\UltraVNC\EnhancedArgon2' -NewName LabDisabled
$ini="$env:ProgramData\UltraVNC\ultravnc.ini"
$contents=[IO.File]::ReadAllText($ini) -replace 'EnableVeNCryptTLS=1','EnableVeNCryptTLS=0'
[IO.File]::WriteAllText($ini,$contents,[Text.Encoding]::ASCII)
Start-Service uvnc_service
Start-Sleep 7
$listener = Get-NetTCPConnection -LocalPort 5900 -State Listen
if (!$listener -or @($listener | Where-Object LocalAddress -ne '127.0.0.1').Count) {throw 'Not private loopback'}
