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
if ($old -ne 'ADB576FB8A6A5D3DFBFEF4DC045C6E7E4794EEFDA41C34D14C2F47DE683BAA32') { throw 'Old release changed' }
# The candidate is a Git blob in this fork. No installer is committed to
# the source tree. Once released, reruns can fetch the same pinned bytes.
$blob='1671d6fee25097ac356458aacaef1ee40d32b402'
$digest='9a4433c49bb8ece3daa3d56dd3d42d7114907cd518890102cda896a824eacca7'
$file='UltraVNC-1.8.4.7-dev.2-x64-zh-TW-Enhanced-Setup.exe'
$endpoint="https://api.github.com/repos/eric2100/UltraVNC/git/blobs/$blob"
try {
    Invoke-WebRequest -Headers @{Authorization="Bearer $env:GH_TOKEN"; Accept='application/vnd.github.raw+json'} -Uri $endpoint -MaximumRedirection 0 -OutFile setup.exe
} catch {
    if ($_.Exception.Response.StatusCode -ne 404) { throw }
    $null = Get-Installer 'v1.8.4.7-dev.2' $file 'setup.exe'
}
if ((Get-FileHash -LiteralPath setup.exe).Hash -ne $digest) {throw 'Candidate digest mismatch'}
Write-Host "PASS candidate $file SHA256 $digest"

