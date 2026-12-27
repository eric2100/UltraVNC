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
$blob='d1226b21de004d6b36309db4ae2710133270cef4'
$digest='19020db126f1adbb6b29bada6642696edde8a3e0d415b171712352bf6aa8f25e'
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

