#requires -Version 5.1
# Standalone lab helper for UltraVNC PR 443. Does not connect to a host.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true, Position=0)]
    [ValidateSet('New','Verify','DeclineUpload','BlockSource','ReadError')]
    [string]$Mode,
    [Parameter(Mandatory=$true, Position=1)]
    [ValidateNotNullOrEmpty()][string]$Path,
    [ValidateSet('Flat','Folder','One','Many','Middle90','Read','Cancel','Empty','Probe')]
    [string]$Case = 'Flat',
    [switch]$Control,
    [string]$OutFile,
    [ValidateRange(0,3600)][int]$Seconds = 0
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$manifestId = 'DDC1A41DD03D8E136BC102B0C2E09D064B18112D85756CF4AF355B0A0325DEA4'
$onWindows = [Environment]::OSVersion.Platform -eq [PlatformID]::Win32NT

function Get-LabPath([string]$Name) {
    $p = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Name)
    $p = [IO.Path]::GetFullPath($p)
    $drive = [IO.Path]::GetPathRoot($p)
    if ($p -eq $drive -or ($onWindows -and ($p.StartsWith('\\') -or $p.Substring(2).Contains(':')))) {
        throw 'Choose a dedicated subdirectory on a local disk.'
    }
    $p = $p.TrimEnd([char[]]@('\','/'))
    for ($s=$p; $s; $s=[IO.Path]::GetDirectoryName($s)) {
        if ([IO.Directory]::Exists($s) -or [IO.File]::Exists($s)) {
            if ([IO.File]::GetAttributes($s) -band [IO.FileAttributes]::ReparsePoint) {
                throw "Reparse point refused: $s"
            }
        }
    }
    return $p
}

function Get-Digest([string]$Name) {
    $f = [IO.File]::Open($Name,'Open','Read','Read')
    try { return [BitConverter]::ToString($sha.ComputeHash($f)).Replace('-','') }
    finally { $f.Dispose() }
}

function Write-NewBytes([string]$Name,[byte[]]$Data) {
    $f = [IO.File]::Open($Name,'CreateNew','Write','None')
    try { $f.Write($Data,0,$Data.Length) }
    finally { $f.Dispose() }
}

function New-Payload {
    if (Test-Path -LiteralPath $root) { throw 'Use a NEW path. Existing targets are never reused.' }
    [void][IO.Directory]::CreateDirectory($root)
    foreach ($r in $rows) {
        $file = [IO.Path]::Combine($root,$r.Path)
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
        $buf = [byte[]]::new([int]$r.Bytes)
        $rng = [Random]::new(443000 + [int]$r.Id)
        $rng.NextBytes($buf)
        Write-NewBytes $file $buf
        if ((Get-Digest $file) -ne $r.SHA256) { throw "Generated data differs from reference: $($r.Path)" }
    }
    Write-Host "READY: $root | 1,029 files, 94,461,953 bytes verified. Flat = 1,024 files, 90 MiB."
}

function Get-Inventory([string]$Dir,[string]$Prefix) {
    foreach ($entry in [IO.DirectoryInfo]::new($Dir).GetFileSystemInfos()) {
        $key = $Prefix + $entry.Name
        if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "Reparse point refused: $key"
        }
        if ($entry -is [IO.DirectoryInfo]) {
            $actualDirs.Add($key,$true)
            Get-Inventory $entry.FullName ($key + '/')
        } else {
            $actual.Add($key,$entry)
        }
    }
}

function Add-Difference($Kind,$Name,$Expected,$Found) {
    $diffs.Add([pscustomobject]@{Kind=$Kind; Path=$Name; Expected=$Expected; Found=$Found})
}

function Test-Payload {
    if (![IO.Directory]::Exists($root)) { throw "Missing directory: $root" }
    $expected = [Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
    $actual = [Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
    $actualDirs = [Collections.Generic.Dictionary[string,bool]]::new([StringComparer]::Ordinal)
    $expectedDirs = [Collections.Generic.Dictionary[string,bool]]::new([StringComparer]::Ordinal)
    $excluded = [Collections.Generic.List[string]]::new()
    $diffs = [Collections.Generic.List[object]]::new()
    [long]$wanted = 0
    [long]$received = 0
    $matched = 0
    foreach ($r in $selected) {
        $key = $r.Path
        if ($Case -ne 'Folder') { $key = $key.Substring(5) }
        if (!$Control -and ($blocked -contains [int]$r.Id)) {
            $excluded.Add($key)
            continue
        }
        $expected.Add($key,$r)
        $wanted += [long]$r.Bytes
        while ($key.Contains('/')) {
            $key = $key.Substring(0,$key.LastIndexOf('/'))
            $expectedDirs[$key] = $true
        }
    }
    if (!$expected.Count) { throw 'Empty reference selection.' }
    Get-Inventory $root ''
    foreach ($k in $expectedDirs.Keys) {
        if (!$actualDirs.ContainsKey($k)) { Add-Difference 'MissingDirectory' $k 'directory' $null }
    }
    foreach ($k in $actualDirs.Keys) {
        if (!$expectedDirs.ContainsKey($k)) { Add-Difference 'ExtraDirectory' $k $null 'directory' }
    }
    foreach ($k in $expected.Keys) {
        if (!$actual.ContainsKey($k)) { Add-Difference 'Missing' $k $expected[$k].SHA256 $null }
    }
    foreach ($k in $actual.Keys) {
        $item = $actual[$k]
        $received += $item.Length
        if (!$expected.ContainsKey($k)) {
            $kind = 'Extra'
            if ($excluded.Contains($k)) { $kind = 'UnexpectedDelivery' }
            elseif ($k -match '(^|/)!UVNCPFT-') { $kind = 'Partial' }
            Add-Difference $kind $k $null $item.Length
            continue
        }
        $ref = $expected[$k]
        try { $hash = Get-Digest $item.FullName }
        catch { Add-Difference 'Unreadable' $k $ref.SHA256 ($_.Exception.GetBaseException().Message); continue }
        if ($item.Length -ne [long]$ref.Bytes) {
            Add-Difference 'Size' $k ([long]$ref.Bytes) $item.Length
        } elseif ($hash -ne $ref.SHA256) {
            Add-Difference 'SHA256' $k $ref.SHA256 $hash
        } else { $matched++ }
    }
    $status = if ($diffs.Count) { 'MISMATCH' } else { 'MATCH' }
    $result = [ordered]@{
        Scope='File inventory and SHA-256 only'; Utc=[DateTime]::UtcNow.ToString('o')
        ManifestSHA256=$manifestId; Case=$Case; Control=[bool]$Control
        ExpectedAbsent=$excluded.ToArray(); ExpectedFiles=$expected.Count; ActualFiles=$actual.Count
        ExpectedBytes=$wanted; ActualBytes=$received; MatchedFiles=$matched
        Status=$status; DifferenceCount=$diffs.Count; Differences=$diffs.ToArray()
    }
    if ($OutFile) {
        $reportPath = Get-LabPath $OutFile
        $prefix = $root + [IO.Path]::DirectorySeparatorChar
        if ($reportPath.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase) -or
            [IO.Path]::GetExtension($reportPath) -ne '.json') { throw 'Choose a new .json file outside the inspected tree.' }
        $json = ConvertTo-Json -InputObject $result -Depth 6
        Write-NewBytes $reportPath ([Text.Encoding]::UTF8.GetBytes($json))
    }
    Write-Host "$Case $status | SHA-256 $matched/$($expected.Count) | bytes $received/$wanted | differences $($diffs.Count)"
    if ($excluded.Count) { Write-Host "Required absent: $($excluded -join ', ')" }
    foreach ($d in ($diffs | Select-Object -First 15)) { Write-Host "  $($d.Kind)  $($d.Path)" }
    if ($diffs.Count -gt 15) { Write-Host 'Showing first 15 only. Use -OutFile for all differences.' }
    if ($diffs.Count) { return 1 }
    return 0
}

function Assert-BlockedOpen([string]$Name) {
    $probe = $null
    try { $probe = [IO.File]::Open($Name,'Open','Read','ReadWrite') }
    catch {
        $errorCode = $_.Exception.GetBaseException().HResult -band 65535
        if ($errorCode -eq 32 -or ($Mode -eq 'DeclineUpload' -and $errorCode -eq 5)) { return }
        throw
    }
    finally { if ($probe) { $probe.Dispose() } }
    throw 'Sharing violation not confirmed.'
}

function Assert-BlockedRead([string]$Name,[long]$Offset) {
    $probe = [IO.File]::Open($Name,'Open','Read','Read')
    try {
        if ($probe.ReadByte() -lt 0) { throw 'First byte unreadable.' }
        $probe.Position = $Offset
        try { [void]$probe.ReadByte() }
        catch {
            if (($_.Exception.GetBaseException().HResult -band 65535) -eq 33) { return }
            throw
        }
        throw 'Range lock did not produce ERROR_LOCK_VIOLATION.'
    } finally { $probe.Dispose() }
}

function Start-Fault {
    if (!$onWindows) { throw 'Windows-only fault setup. Use a local NTFS test directory.' }
    if (![IO.Directory]::Exists($root)) { throw 'Test directory must exist.' }
    if ($Mode -eq 'DeclineUpload' -and [IO.Directory]::GetFileSystemEntries($root).Length) {
        throw 'DeclineUpload needs a fresh, empty destination.'
    }
    $locks = [Collections.Generic.List[IO.FileStream]]::new()
    try {
        foreach ($id in $blocked) {
            $row = $rows[($id - 1)]
            $name = $row.Path.Substring(5)
            if ($Mode -eq 'DeclineUpload') {
                # Server opens the temporary name. Only this new placeholder is removed on close.
                $target = [IO.Path]::Combine($root,('!UVNCPFT-' + $name))
                $h = [IO.FileStream]::new($target,[IO.FileMode]::CreateNew,[IO.FileAccess]::ReadWrite,
                    [IO.FileShare]::None,4096,[IO.FileOptions]::DeleteOnClose)
                $locks.Add($h)
                Assert-BlockedOpen $target
            } else {
                $target = Get-LabPath ([IO.Path]::Combine($root,$name))
                if ((Get-Digest $target) -ne $row.SHA256) { throw "Source differs: $name" }
                if ($Mode -eq 'BlockSource') {
                    $h = [IO.File]::Open($target,'Open','Read','None')
                    $locks.Add($h)
                    Assert-BlockedOpen $target
                } else {
                    # Permit Viewer to open the file for reading. Fail only a later ReadFile.
                    $h = [IO.File]::Open($target,'Open','Read','Read')
                    $locks.Add($h)
                    $h.Lock(8MB,64KB)
                    Assert-BlockedRead $target 8MB
                }
            }
            Write-Host "Checked: $target"
        }
        Write-Host "ARMED: $Mode / $Case. Keep this console open during the transfer."
        if ($Seconds) { Start-Sleep -Seconds $Seconds }
        else { [void](Read-Host 'Press ENTER only AFTER the batch stops to release all locks') }
    } finally {
        foreach ($h in $locks) { $h.Dispose() }
        Write-Host 'Lab handles closed.'
    }
}

$sha = [Security.Cryptography.SHA256]::Create()
$code = 2
try {
    $root = Get-LabPath $Path
    $manifest = Join-Path $PSScriptRoot 'Manifest.csv'
    if ((Get-Digest $manifest) -ne $manifestId) { throw 'Manifest.csv differs from the packaged reference.' }
    $rows = @(Import-Csv -LiteralPath $manifest -Encoding UTF8)
    if ($Mode -ne 'Verify' -and ($Control -or $OutFile)) { throw '-Control and -OutFile apply to Verify only.' }
    if ($Mode -in @('New','Verify') -and $Seconds) { throw '-Seconds applies to locks only.' }
    if ($Mode -eq 'New' -and $PSBoundParameters.ContainsKey('Case')) { throw 'New always generates the entire dataset. Omit -Case.' }
    $blocked = @()
    switch ($Case) {
        'Flat'     { $selected = $rows[0..1023] }
        'Folder'   { $selected = $rows }
        'One'      { $selected = $rows[0..2]; $blocked = @(2) }
        'Many'     { $selected = $rows[0..9]; $blocked = @(2..9) }
        'Middle90' { $selected = $rows[0..1023]; $blocked = @(512) }
        'Read'     { $selected = $rows[1020..1022]; $blocked = @(1022) }
        'Cancel'   { $selected = $rows[1020..1023]; $blocked = @(1022..1024) }
        'Empty'    { $selected = $rows[1016..1019] }
        'Probe'    { $selected = @($rows[0]) }
    }
    if ($Mode -eq 'New') { New-Payload; $code = 0 }
    elseif ($Mode -eq 'Verify') { $code = Test-Payload }
    else {
        if ($Mode -eq 'ReadError') {
            if ($Case -ne 'Read') { throw 'ReadError requires -Case Read.' }
        } elseif ($Case -notin @('One','Many','Middle90')) { throw 'Use -Case One, Many or Middle90.' }
        Start-Fault
        $code = 0
    }
} catch {
    [Console]::Error.WriteLine("ERROR: " + $_.Exception.Message)
    $code = 2
} finally { $sha.Dispose() }
exit $code
