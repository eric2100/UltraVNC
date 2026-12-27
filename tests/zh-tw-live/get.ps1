$ErrorActionPreference = 'Stop'
function Get-Installer([string]$Tag, [string]$Name, [string]$Local) {
    $r = gh api "repos/eric2100/UltraVNC/releases/tags/$Tag" | ConvertFrom-Json
    if ($LASTEXITCODE -or $r.tag_name -cne $Tag -or $r.draft) {throw "Release missing: $Tag"}
    $assets = @($r.assets | Where-Object {$_.name -ceq $Name -and $_.state -eq 'uploaded'})
    if ($assets.Count -ne 1) {throw "Incorrect asset for $Tag ($($r.assets.name))"}
    $url="https://github.com/eric2100/UltraVNC/releases/download/$Tag/$Name"
    if ($assets[0].browser_download_url -cne $url) {throw "Unexpected URL"}
    curl.exe -fsSL --retry 3 --proto '=https' -o $Local $url
    if ($LASTEXITCODE) {throw "Download failed"}
    $hash = (Get-FileHash -LiteralPath $Local).Hash
    Write-Host "$Tag SHA256 $hash bytes $((Get-Item -LiteralPath $Local).Length)"
    if ("sha256:$hash" -ne $assets[0].digest) {throw "Digest mismatch: $Tag"}
    return $hash
}
$old = Get-Installer 'v1.8.4.6-dev.4' 'UltraVNC-1.8.4.6-dev-x64-zh-TW-Enhanced-Setup.exe' 'setup-old.exe'
$new = Get-Installer 'v1.8.4.7-dev.1' 'UltraVNC-1.8.4.7-dev-x64-zh-TW-Enhanced-Setup.exe' 'setup.exe'
if ($new -ne '514C2FED95AE47A0774D5D6C854FCE6EAC40602D3FF315E9E863B75701C157C2') {throw 'Unexpected new setup'}

