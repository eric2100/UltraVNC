$ErrorActionPreference="Stop"
$exe=@(Get-ChildItem "$env:GITHUB_WORKSPACE\src" -Recurse -Filter vncviewer.exe | Where-Object FullName -match 'Release')
if ($exe.Count -ne 1) { $exe.FullName; throw "Expected one Viewer" }
New-Item -Type Directory -Force C:\UVNCTest\viewer
Copy-Item $exe[0].FullName $env:VIEWER_EXE
Get-FileHash $env:VIEWER_EXE