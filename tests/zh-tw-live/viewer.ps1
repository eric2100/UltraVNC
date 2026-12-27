$ErrorActionPreference='Stop'
if ($env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or $env:GITHUB_REPOSITORY -ne 'eric2100/UltraVNC' -or $env:LAB_ROLE -ne 'viewer') {throw 'Lab only'}
$p=Start-Process -FilePath (Resolve-Path .\setup.exe).Path -ArgumentList @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/SP-','/LANG=zhtw','/DIR=C:\UVNCTest\viewer','/TYPE=viewer','/COMPONENTS=UltraVNC_Viewer','/TASKS=""',('/LOG="'+$env:RUNNER_TEMP+'\viewer.log"')) -PassThru
if (!$p.WaitForExit(120000) -or $p.ExitCode -ne 0) {
    Get-Content "$env:RUNNER_TEMP\viewer.log" -Tail 14
    throw 'Cannot install viewer'
}
$f=Get-Item -LiteralPath $env:VIEWER_EXE
$v=$f.VersionInfo
if ("$($v.FileMajorPart).$($v.FileMinorPart).$($v.FileBuildPart).$($v.FilePrivatePart)" -ne '1.8.4.7') {throw 'Incorrect Viewer version'}
Write-Host "PASS Installed Viewer x64, file version $($v.FileVersion), SHA256 $((Get-FileHash $f.FullName).Hash)"

