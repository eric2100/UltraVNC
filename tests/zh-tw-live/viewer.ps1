$ErrorActionPreference='Stop'
if ($env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or $env:GITHUB_ACTIONS -ne 'true' -or $env:GITHUB_REPOSITORY -ne 'eric2100/UltraVNC' -or $env:RUNNER_OS -ne 'Windows') { throw 'CI only' }
New-Item -ItemType Directory -Force C:\UVNCTest\viewer | Out-Null
Copy-Item candidate/vncviewer.exe $env:VIEWER_EXE
Get-FileHash $env:VIEWER_EXE
