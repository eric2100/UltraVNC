#requires -Version 5.1
# Only synthetic local copies. No network, desktop or Viewer automation.
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$tool = Join-Path $PSScriptRoot 'UVNC443.ps1'
$rows = @(Import-Csv -LiteralPath (Join-Path $PSScriptRoot 'Manifest.csv') -Encoding UTF8)
$work = Join-Path ([IO.Path]::GetTempPath()) ('uvnc443-' + [guid]::NewGuid().ToString('N'))
$src = Join-Path $work '測試 Payload'
$checks = [Collections.Generic.List[string]]::new()
$created = $false
$exitCode = 2

function Confirm-Step([string]$Label,[int]$Code) {
    if ($Code -ne 0) { throw "$Label returned $Code" }
    $checks.Add($Label)
}
function Copy-Sample([string]$Name,[int[]]$Ids) {
    $dest = Join-Path $work $Name
    [void][IO.Directory]::CreateDirectory($dest)
    foreach ($id in $Ids) {
        $key = $rows[($id-1)].Path
        [IO.File]::Copy((Join-Path $src $key),(Join-Path $dest $key.Substring(5)))
    }
    return $dest
}
function Confirm-Inventory([string]$Name,[string]$TestCase,[string]$Directory,[int]$ExpectedCount,
                           [string[]]$Kinds=@(),[switch]$Full) {
    $report = Join-Path $work ($Name + '.json')
    & $tool Verify $Directory -Case $TestCase -Control:$Full -OutFile $report
    $rc = $LASTEXITCODE
    $wantedCode = if ($Kinds.Count) { 1 } else { 0 }
    if ($rc -ne $wantedCode) { throw "$Name exit $rc, expected $wantedCode" }
    $result = Get-Content -Raw -Encoding UTF8 -LiteralPath $report | ConvertFrom-Json
    if ($result.ExpectedFiles -ne $ExpectedCount -or $result.DifferenceCount -ne $Kinds.Count) {
        throw "Unexpected totals: $Name"
    }
    $observed = @($result.Differences | ForEach-Object { $_.Kind } | Sort-Object)
    if (($observed -join '|') -ne (($Kinds | Sort-Object) -join '|')) { throw "Wrong differences: $Name" }
    if (!$Kinds.Count -and ($result.Status -ne 'MATCH' -or $result.MatchedFiles -ne $ExpectedCount)) {
        throw "Unexpected status: $Name"
    }
    if ($Kinds.Count -and $result.Status -ne 'MISMATCH') { throw "Expected mismatch: $Name" }
    $checks.Add($Name)
}

try {
    if (Test-Path -LiteralPath $work) { throw 'Temporary directory already exists.' }
    [void][IO.Directory]::CreateDirectory($work)
    $created = $true
    Write-Host 'Local self-test. MISMATCH lines in the negative checks are expected.'
    & $tool New $src
    Confirm-Step 'generate' $LASTEXITCODE
    $flat = Join-Path $src 'Flat'
    $copy = Join-Path $work 'Copy'
    Copy-Item -LiteralPath $src -Destination $copy -Recurse
    $copyFlat = Join-Path $copy 'Flat'
    Confirm-Inventory 'folder-copy' Folder $copy 1029
    Confirm-Inventory 'flat-copy' Flat $copyFlat 1024
    $one = Copy-Sample 'OneSample' @(1,3)
    Confirm-Inventory 'first-and-last' One $one 2
    $many = Copy-Sample 'ManySample' @(1,10)
    Confirm-Inventory 'eight-skips' Many $many 2
    $read = Copy-Sample 'ReadSample' @(1021,1023)
    Confirm-Inventory 'read-gap' Read $read 2
    $stop = Copy-Sample 'Stopped' @(1021)
    Confirm-Inventory 'cancelled' Cancel $stop 1
    $retry = Copy-Sample 'Retry' (1021..1024)
    Confirm-Inventory 'retry' Cancel $retry 4 -Full
    $empties = Copy-Sample 'EmptySample' (1017..1020)
    Confirm-Inventory 'empty-files' Empty $empties 4
    $probe = Copy-Sample 'ProbeSample' @(1)
    Confirm-Inventory 'follow-up' Probe $probe 1
    $busy = [IO.File]::Open((Join-Path $probe '0001-data.bin'),'Open','Read','None')
    try { Confirm-Inventory 'unreadable' Probe $probe 1 @('Unreadable') }
    finally { $busy.Dispose() }
    $all = Copy-Sample 'AllThree' (1..3)
    Confirm-Inventory 'control' One $all 3 -Full
    Confirm-Inventory 'unexpected-delivery' One $all 2 @('UnexpectedDelivery')
    Confirm-Inventory 'missing-successor' One $probe 2 @('Missing')
    [IO.File]::Delete((Join-Path $copyFlat '0512-data.bin'))
    Confirm-Inventory 'middle-90' Middle90 $copyFlat 1023
    Confirm-Inventory 'missing-middle' Flat $copyFlat 1024 @('Missing')
    $f = Join-Path $copyFlat '0001-data.bin'
    $data = [IO.File]::ReadAllBytes($f)
    $data[5] = $data[5] -bxor 1
    [IO.File]::WriteAllBytes($f,$data)
    [IO.File]::WriteAllBytes((Join-Path $copyFlat '0002-data.bin'),[byte[]]@(1))
    [IO.File]::WriteAllText((Join-Path $copyFlat 'extra.txt'),'extra')
    [IO.File]::WriteAllText((Join-Path $copyFlat '!UVNCPFT-0512-data.bin'),'partial')
    [void][IO.Directory]::CreateDirectory((Join-Path $copyFlat 'extra directory'))
    Confirm-Inventory 'corruption' Middle90 $copyFlat 1023 @('SHA256','Size','Extra','Partial','ExtraDirectory')
    if ([Environment]::OSVersion.Platform -eq [PlatformID]::Win32NT) {
        $empty = Join-Path $work 'Receive'
        [void][IO.Directory]::CreateDirectory($empty)
        & $tool DeclineUpload $empty -Case One -Seconds 1
        Confirm-Step 'temporary-name-lock' $LASTEXITCODE
        if ([IO.Directory]::GetFileSystemEntries($empty).Length) { throw 'Placeholder left behind.' }
        & $tool BlockSource $flat -Case Many -Seconds 1
        Confirm-Step 'open-locks' $LASTEXITCODE
        & $tool ReadError $flat -Case Read -Seconds 1
        Confirm-Step 'read-lock' $LASTEXITCODE
        Confirm-Inventory 'after-release' Folder $src 1029
    } else { Write-Host 'SKIP: Windows lock probes and release check.' }
    Write-Host "PASS: $($checks.Count) local checks. No UltraVNC transfer attempted."
    $exitCode = 0
} catch {
    [Console]::Error.WriteLine("SELF-TEST ERROR: " + $_.Exception.Message)
} finally {
    if ($created) { [IO.Directory]::Delete($work,$true) }
}
exit $exitCode
