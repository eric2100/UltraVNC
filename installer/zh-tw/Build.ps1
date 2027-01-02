#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$OfficialSetup,
    [string]$VcpkgRoot = $env:VCPKG_ROOT,
    [string]$Dependencies,
    [string]$MSBuild,
    [string]$InnoCompiler = (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'),
    [string]$InnoUnpacker = 'innounp.exe',
    [string]$OutDir
)

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
$OfficialSetup = (Resolve-Path -LiteralPath $OfficialSetup).Path
$officialHash = 'DCB0870A2023E824F158201DF04AF8D559BED2C76217747E31320B333124F371'
# Same-version enhanced donor is used only for unchanged installer resources.
$previousHash = '2FDADA2EEFCD86F32DAFD2A12C4D89F6695B40149BC3AD7C8BCF17DC67018092'
if ((Get-FileHash -LiteralPath $OfficialSetup -Algorithm SHA256).Hash -notin @($officialHash, $previousHash)) {
    throw 'Expected the pinned official installer or the pinned 1.8.4.8-1 enhanced installer.'
}

function Invoke-BuildTool {
    param([string]$Executable, [string[]]$ToolArguments)
    & $Executable @ToolArguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Executable failed with exit code $LASTEXITCODE."
    }
}

if (!$MSBuild) {
    $programFilesX86 = [Environment]::GetEnvironmentVariable('ProgramFiles(x86)')
    $vswhere = Join-Path $programFilesX86 'Microsoft Visual Studio\Installer\vswhere.exe'
    $MSBuild = & $vswhere -latest -products '*' -requires Microsoft.Component.MSBuild -find 'MSBuild\Current\Bin\amd64\MSBuild.exe' |
        Select-Object -First 1
    if (!$MSBuild) { throw 'Install Visual Studio 2022 Build Tools with Desktop development with C++ or supply -MSBuild.' }
}

if (!$OutDir) { $OutDir = Join-Path $repo 'out\zh-tw' }
$OutDir = [IO.Path]::GetFullPath($OutDir)
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null

if (!$Dependencies) {
    if (!$VcpkgRoot) { throw 'Set VCPKG_ROOT or supply -VcpkgRoot or -Dependencies.' }
    $vcpkgInstall = Join-Path $OutDir 'vcpkg_installed'
    Invoke-BuildTool (Join-Path $VcpkgRoot 'vcpkg.exe') @(
        'install', '--triplet=x64-windows-static', "--x-manifest-root=$repo", "--x-install-root=$vcpkgInstall"
    )
    $Dependencies = Join-Path $vcpkgInstall 'x64-windows-static'
}
$Dependencies = (Resolve-Path -LiteralPath $Dependencies).Path

Invoke-BuildTool 'git' @('-C', $repo, 'submodule', 'update', '--init', '--', '3rdparty/noVNC')
$rebuilt = [ordered]@{
    'vncviewer\vncviewer.vcxproj' = @('vncviewer\x64\Release\vncviewer.exe', 'vncviewer.exe')
    'winvnc\winvnc\winvnc.vcxproj' = @('winvnc\winvnc\x64\Release\winvnc.exe', 'winvnc.exe')
    'TokenValidator\TokenValidator.vcxproj' = @('TokenValidator\x64\Release\TokenValidator.dll', 'TokenValidator.dll')
    'TokenValidator\TokenSetup.vcxproj' = @('TokenValidator\x64\Release\TokenSetup.exe', 'TokenSetup.exe')
    'repeater\repeater.vcxproj' = @('repeater\x64\Release\repeater.exe', 'repeater.exe')
    'setpasswd\setpasswd\setpasswd.vcxproj' = @('setpasswd\setpasswd\Release\setpasswd.exe', 'setpasswd.exe')
    'winvnc\createpassword\createpassword.vcxproj' = @('winvnc\createpassword\x64\Release\createpassword.exe', 'createpassword.exe')
    'addon\ms-logon\MSLogonACL\MSLogonACL.vcxproj' = @('addon\ms-logon\MSLogonACL\x64\Release\MSLogonACL.exe', 'MSLogonACL.exe')
    'translations\vncviewer\ChineseTW\UltraVNC_language_chinese_tw.vcxproj' = @('translations\vncviewer\ChineseTW\x64\Release\vnclang_zhtw.dll', 'languages\vnclang_zhtw.dll')
    'translations\winvnc\ChineseTW\UltraVNC_Server_language_chinese_tw.vcxproj' = @('translations\winvnc\ChineseTW\x64\Release\winvnclang_zhtw.dll', 'languages\winvnclang_zhtw.dll')
}

# An upstream pre-link step writes WinVNC's build timestamp to this directory.
New-Item -ItemType Directory -Path (Join-Path $repo 'winvnc\x64\Release') -Force | Out-Null
foreach ($prj in $rebuilt.Keys) {
    Invoke-BuildTool $MSBuild @(
        (Join-Path $repo $prj), '/m', '/nologo', '/v:quiet', '/p:Configuration=Release',
        '/p:Platform=x64', '/p:PlatformToolset=v143', '/p:VcpkgEnabled=false',
        '/p:PreBuildEventUseInBuild=false', '/p:PostBuildEventUseInBuild=false',
        "/p:ZhTwDependencies=$Dependencies"
    )
}

$stageRoot = Join-Path $OutDir ([Guid]::NewGuid().ToString('N'))
$donor = Join-Path $stageRoot 'official'
$stage = Join-Path $stageRoot 'setup'
$app = Join-Path $stage '64\xp'
foreach ($dir in @($donor, $app, (Join-Path $stage 'text'), (Join-Path $stage 'icon'),
        (Join-Path $stage 'art'), (Join-Path $stage 'download'), (Join-Path $stage 'payload\languages'))) {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
}
Invoke-BuildTool $InnoUnpacker @('-x', '-m', '-b', '-q', "-d$donor", $OfficialSetup)
$stockApp = Join-Path $donor '{app}'
$stockTmp = Join-Path $donor '{tmp}'
Get-ChildItem -LiteralPath $stockApp | Copy-Item -Destination $app -Recurse

$installerInputs = [ordered]@{
    (Join-Path $stockApp 'UVNC_Launch.exe') = '64\UVNC_Launch.exe'
    (Join-Path $stockApp 'ultravnc.cer') = 'ultravnc.cer'
    (Join-Path $PSScriptRoot 'text\Changes.txt') = 'text\Changes.txt'
    (Join-Path $stockApp 'Licence.txt') = 'text\Licence.txt'
    (Join-Path $PSScriptRoot 'text\Info.txt') = 'text\Info.txt'
    (Join-Path $stockTmp 'UltraVNC.ico') = 'icon\UltraVNC.ico'
    (Join-Path $stockTmp 'isxdl.dll') = 'download\isxdl.dll'
    (Join-Path $PSScriptRoot 'art\remote-desktops.png') = 'art\remote-desktops.png'
    (Join-Path $PSScriptRoot 'art\setup-symbol.png') = 'art\setup-symbol.png'
    (Join-Path $PSScriptRoot 'UltraVNC-ZhTW.iss') = 'UltraVNC-ZhTW.iss'
    (Join-Path $PSScriptRoot 'ChineseTraditional.isl') = 'ChineseTraditional.isl'
    (Join-Path $PSScriptRoot 'Remote-Update.ps1') = 'Remote-Update.ps1'
    (Join-Path $PSScriptRoot 'Update-Check.ps1') = '64\xp\Update-Check.ps1'
    (Join-Path $repo 'docs\secure-mode\Secure-Settings.ps1') = '64\xp\Secure-Settings.ps1'
    (Join-Path $repo 'docs\secure-mode\Set-SecureServer.ps1') = '64\xp\Set-SecureServer.ps1'
    (Join-Path $repo 'docs\secure-mode\Start-SecureViewer.ps1') = '64\xp\Start-SecureViewer.ps1'
    (Join-Path $PSScriptRoot 'text\Changes-zh-TW.txt') = 'text\Changes-zh-TW.txt'
    (Join-Path $PSScriptRoot 'text\Info-zh-TW.txt') = 'text\Info-zh-TW.txt'
}
foreach ($inputFile in $installerInputs.Keys) {
    Copy-Item -LiteralPath $inputFile -Destination (Join-Path $stage $installerInputs[$inputFile])
}
foreach ($result in $rebuilt.Values) {
    Copy-Item -LiteralPath (Join-Path $repo $result[0]) -Destination (Join-Path $app $result[1]) -Force
}

$remoteFiles = @(
    'winvnc.exe', 'vncviewer.exe', 'authadmin.dll', 'authSSP.dll', 'ddengine64.dll', 'logging.dll',
    'logmessages.dll', 'MSLogonACL.exe', 'TokenSetup.exe', 'TokenValidator.dll', 'uvnckeyboardhelper.exe',
    'vnchooks.dll', 'languages\vnclang_zhtw.dll', 'languages\winvnclang_zhtw.dll', 'Update-Check.ps1',
    'Secure-Settings.ps1', 'Set-SecureServer.ps1', 'Start-SecureViewer.ps1'
)
$manifest = foreach ($relativePath in $remoteFiles) {
    $payloadFile = Join-Path $app $relativePath
    Copy-Item -LiteralPath $payloadFile -Destination (Join-Path $stage "payload\$relativePath")
    [ordered]@{ Path = $relativePath; Hash = (Get-FileHash -LiteralPath $payloadFile -Algorithm SHA256).Hash }
}
$manifest | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $stage 'payload.json') -Encoding utf8

Invoke-BuildTool $InnoCompiler @((Join-Path $stage 'UltraVNC-ZhTW.iss'))
$filename = 'UltraVNC-1.8.4.8-dev-3-x64-zh-TW-Enhanced-Setup.exe'
$installer = Join-Path $OutDir $filename
Copy-Item -LiteralPath (Join-Path $stage "setupfile\$filename") -Destination $installer
Get-FileHash -LiteralPath $installer -Algorithm SHA256
