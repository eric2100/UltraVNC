# Production inputs are copied from the verified candidate. No files from the test tree are installed.
$ErrorActionPreference='Stop'
if ($env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or $env:LAB_ROLE -ne 'server') { throw 'Isolated server build only' }
function Get-PinnedTool($url,$file,$digest) {
    curl.exe -fsSL --retry 3 --proto '=https' -o $file $url
    if ($LASTEXITCODE -or (Get-FileHash -LiteralPath $file).Hash -ne $digest) { throw "Unverified build tool: $file" }
}
Get-PinnedTool 'https://raw.githubusercontent.com/jrathlev/InnoUnpacker-Windows-GUI/07ee3b1a05a26fa27a0efe110fe78dfa72c06c71/innounp-2/bin/innounp-270.zip' 'unpack.zip' 'D5514CAC741F12CA94F642EACD30D514D820DCE016E4D016325413DF472C34EA'
Get-PinnedTool 'https://github.com/jrsoftware/issrc/releases/download/is-6_7_2/innosetup-6.7.2.exe' 'compiler.exe' '9f27f8386e554eb093336a1ca5c2dcacb7dbf04ab020889491d7ac53c38a12ff'
Expand-Archive unpack.zip unpack
$proc=Start-Process -FilePath (Resolve-Path compiler.exe).Path -ArgumentList @('/CURRENTUSER','/VERYSILENT','/NORESTART','/SUPPRESSMSGBOXES','/DIR=C:\UV47Tools\Inno') -PassThru -Wait
if ($proc.ExitCode) { throw 'Compiler install failed' }
# Probe Windows PowerShell exactly as a hidden Inno console child, without running the update.
@'
import subprocess as s
p = s.run(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command",
    "$ErrorActionPreference='Stop'; [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false); 'ok'"],
    creationflags=s.CREATE_NO_WINDOW, capture_output=True)
print("PS5 hidden encoding assignment diagnostic:", p.returncode, p.stdout[:120], p.stderr[:220])
'@ | python -
if ($LASTEXITCODE) {throw 'Console probe failed'}
$src=(Resolve-Path '..\..\installer\zh-tw').Path
$work=(New-Item -ItemType Directory 'build').FullName
& .\unpack\innounp.exe -x -m -b -q '-doriginal' 'setup.exe'
if ($LASTEXITCODE) { throw 'Unpack failed' }
$stock=(Resolve-Path -LiteralPath 'original\{app}').Path
$aux=(Resolve-Path -LiteralPath 'original\{tmp}').Path
$dest="$work\64\xp"
New-Item -ItemType Directory -Path $dest,"$work\icon","$work\download" | Out-Null
Get-ChildItem -LiteralPath $stock | Copy-Item -Destination $dest -Recurse
Copy-Item -LiteralPath "$stock\UVNC_Launch.exe" "$work\64\UVNC_Launch.exe"
Copy-Item -LiteralPath "$stock\ultravnc.cer" $work
Copy-Item -LiteralPath "$aux\UltraVNC.ico" "$work\icon"
Copy-Item -LiteralPath "$aux\isxdl.dll" "$work\download"
Copy-Item -LiteralPath "$src\text","$src\art" -Recurse -Destination $work
Copy-Item -LiteralPath "$stock\Licence.txt" "$work\text" -Force
Copy-Item -LiteralPath "$src\ChineseTraditional.isl","$src\UltraVNC-ZhTW.iss","$src\Remote-Update.ps1" -Destination $work
Copy-Item -LiteralPath "$aux\remote-assets\payload","$aux\remote-assets\payload.json" -Destination $work -Recurse
$items=Get-Content -LiteralPath "$work\payload.json" -Raw | ConvertFrom-Json
if ($items.Count -ne 15) { throw 'Missing manifest entries' }
foreach ($file in $items) {
    foreach ($dir in "$work\payload",$dest) {
        if ((Get-FileHash -LiteralPath (Join-Path $dir $file.Path)).Hash -ne $file.Hash) {throw "Mismatch: $($file.Path)"}
    }
}
& 'C:\UV47Tools\Inno\ISCC.exe' /Qp "$work\UltraVNC-ZhTW.iss"
if ($LASTEXITCODE) { throw 'Compile failed' }
$setup=(Resolve-Path "$work\setupfile\UltraVNC-1.8.4.7-dev.2-x64-zh-TW-Enhanced-Setup.exe").Path
& .\unpack\innounp.exe -x -m -b -q '-drecheck' $setup
if ($LASTEXITCODE) { throw 'Recheck failed' }
$files=@(Get-ChildItem -LiteralPath 'original\{app}','original\{tmp}' -File -Recurse)
foreach ($f in $files) {
    $rel=[IO.Path]::GetRelativePath((Resolve-Path original).Path,$f.FullName)
    $expected=if ($rel -eq '{tmp}\Remote-Update.ps1') { "$src\Remote-Update.ps1" } else { $f.FullName }
    if ((Get-FileHash -LiteralPath "recheck\$rel").Hash -ne (Get-FileHash -LiteralPath $expected).Hash) {throw "Content changed: $rel"}
}
Copy-Item -LiteralPath $setup -Destination 'setup.exe' -Force
Write-Host "PASS verified $($files.Count) files after repack, 15 identical payload pairs. Installer SHA256 $((Get-FileHash setup.exe).Hash)"
