$ErrorActionPreference='Stop'
curl.exe -fsSL --retry 3 https://raw.githubusercontent.com/jrathlev/InnoUnpacker-Windows-GUI/07ee3b1a05a26fa27a0efe110fe78dfa72c06c71/innounp-2/bin/innounp-270.zip -o unpack.zip
if ((Get-FileHash unpack.zip).Hash -ne 'D5514CAC741F12CA94F642EACD30D514D820DCE016E4D016325413DF472C34EA') {throw 'Unpacker digest'}
Expand-Archive unpack.zip unpack
./unpack/innounp.exe -x -m -b -q '-doriginal' setup.exe
New-Item -Type Directory -Force C:\UVNCTest\viewer
Copy-Item -LiteralPath 'original\{app}\vncviewer.exe' -Destination $env:VIEWER_EXE
Get-FileHash $env:VIEWER_EXE
Copy-Item -LiteralPath 'original\{app}\Start-SecureViewer.ps1' -Destination 'C:\UVNCTest\viewer\Start-SecureViewer.ps1'
if ((Get-FileHash -LiteralPath 'C:\UVNCTest\viewer\Start-SecureViewer.ps1').Hash -ne (Get-FileHash -LiteralPath '../../docs/secure-mode/Start-SecureViewer.ps1').Hash) {throw 'Installed Viewer helper mismatch'}
