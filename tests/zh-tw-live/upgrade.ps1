# Runs only on disposable GitHub-hosted Windows test machines. Requires PowerShell 7.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('Provision','Upgrade','Cleanup','Inspect')][string]$Phase,
    [ValidateRange(1024,65535)][int]$Port=5900,
    [string]$OldSetup='.\setup.exe',
    [string]$Setup='.\setup.exe'
)
$ErrorActionPreference='Stop'
if ($env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or $env:GITHUB_ACTIONS -ne 'true' -or
    $env:GITHUB_REPOSITORY -ne 'eric2100/UltraVNC' -or $env:RUNNER_OS -ne 'Windows' -or
    $PSVersionTable.PSVersion.Major -lt 7) { throw 'Requires a disposable Windows GitHub-hosted runner in the test repository' }
$homeDir='C:\UVNCTest\server'
$binary="$homeDir\winvnc.exe"
$config="$env:ProgramData\UltraVNC\ultravnc.ini"
$log="$env:RUNNER_TEMP\uvnc-remote-wizard.log"
$report="$env:RUNNER_TEMP\uvnc-remote-result.json"
$rootData='C:\UV47Data'
$serviceName='uvnc_service'
$jobPattern='UltraVNC-RemoteUpdate-*'
function Log47([string]$s) { Write-Host "$([datetime]::UtcNow.ToString('o')) $s" }
function Get-ServerService { Get-CimInstance Win32_Service -Filter "Name='$serviceName'" }
function Assert-Running {
    $s=Get-ServerService
    if ($s.State -ne 'Running' -or !$s.ProcessId -or !$s.PathName.ToLowerInvariant().Contains($binary.ToLowerInvariant())) {
        throw 'Expected test WinVNC service is not running'
    }
    $s.ProcessId
}
function Get-Version47([string]$name) {
    $v=[Diagnostics.FileVersionInfo]::GetVersionInfo($name)
    "$($v.FileMajorPart).$($v.FileMinorPart).$($v.FileBuildPart).$($v.FilePrivatePart)"
}
function Test-Listener {
    $listen=@([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners() |
        Where-Object Port -eq $Port)
    if ($listen.Where({$_.Address.ToString() -ne '127.0.0.1'}).Count) {
        Stop-Service $serviceName -ErrorAction SilentlyContinue
        throw "Listener on a non-loopback address at port $Port"
    }
    return $listen.Count -eq 1
}
function Get-PeerPorts {
    [Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpConnections() |
        Where-Object { $_.LocalEndPoint.Address.ToString() -eq '127.0.0.1' -and
            $_.LocalEndPoint.Port -eq $Port -and $_.State -eq 'Established' } |
        ForEach-Object { $_.RemoteEndPoint.Port }
}
function Read-Settings {
    $result=@{}
    foreach ($row in [IO.File]::ReadAllLines($config)) {
        if ($row -match '^\s*([^=;]+?)\s*=\s*(.+?)\s*$') { $result[$Matches[1]]=$Matches[2] }
    }
    $result
}

if ($Phase -eq 'Inspect') {
    $null=Assert-Running
    if (!(Test-Listener) -or (Get-Version47 $binary) -ne '1.8.4.8') { throw 'New WinVNC is unavailable' }
    return
}
if ($Phase -eq 'Cleanup') {
    $svc=Get-ServerService
    if ($svc -and $svc.PathName.ToLowerInvariant().Contains($binary.ToLowerInvariant())) {
        Stop-Service $serviceName
        Log47 'Test server stopped. Runner will be discarded.'
    }
    return
}

if ($Phase -eq 'Provision') {
    if ($env:UVNC_TEST_PASSWORD -cnotmatch '^[A-Za-z0-9]{8}$') { throw 'Missing temporary VNC credential' }
    if ((Get-ServerService) -or (Test-Path $config) -or (Test-Path $binary) -or (Test-Listener)) { throw 'Require a fresh runner' }
    Log47 "Installing old release into $homeDir without starting the service"
    $oldLog="$env:RUNNER_TEMP\uvnc-old-install.log"
    $proc=Start-Process -FilePath (Resolve-Path -LiteralPath $OldSetup).Path -ArgumentList @(
        '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/SP-','/LANG=zhtw',"/DIR=$homeDir",
        '/TYPE=server','/COMPONENTS=UltraVNC_Server','/TASKS=""',('/LOG="'+$oldLog+'"')
    ) -PassThru
    if (!$proc.WaitForExit(120000) -or $proc.ExitCode -ne 0) {
        Get-Content $oldLog -Tail 12 -ErrorAction SilentlyContinue
        throw "Old installer did not finish successfully ($($proc.ExitCode))"
    }
    if ((Get-Version47 $binary) -ne '1.8.4.8') { throw 'Unexpected original WinVNC version' }
    # Remove the two installer-created application rules before any server process starts.
    foreach ($protocol in 'TCP','UDP') {
        & netsh.exe advfirewall firewall delete rule "name=UltraVNC Server $protocol" "program=$binary" | Out-Null
    }
    if ((Get-ServerService) -or (Test-Listener)) { throw 'Old installer unexpectedly enabled the service' }
    $ini=@"
[admin]
Language=zhtw
LoopbackOnly=1
AllowLoopback=1
AllowLoopbackWithoutAuth=0
AuthRequired=1
Secure=0
MSLogonRequired=0
UseDSMPlugin=0
EnableVeNCryptTLS=1
VeNCryptAllowLegacyAuth=1
UseIpv6=0
HTTPConnect=0
SocketConnect=1
AutoPortSelect=0
PortNumber=$Port
QuerySetting=2
InputsEnabled=1
FileTransferEnabled=1
FTUserImpersonation=1
FileTransferRoot=$rootData
FileTransferTimeout=120
DisableTrayIcon=1
[poll]
PollFullScreen=1
EnableHook=0
EnableDriver=0
autocapt=0
MaxFPS=5
"@
    [IO.File]::WriteAllText($config, ($ini -replace "\r?\n", "`r`n")+"`r`n", [Text.Encoding]::ASCII)
    $pass=Start-Process -FilePath "$homeDir\createpassword.exe" -ArgumentList $env:UVNC_TEST_PASSWORD -WorkingDirectory $homeDir -PassThru
    if (!$pass.WaitForExit(20000) -or $pass.ExitCode -ne 0 -or !(Read-Settings).passwd) { throw 'Temporary credential setup failed' }
    $cert = New-SelfSignedCertificate -DnsName localhost -CertStoreLocation Cert:\LocalMachine\My -KeyAlgorithm RSA -KeyLength 2048 -KeySpec KeyExchange -Provider 'Microsoft RSA SChannel Cryptographic Provider'
    $key='HKLM:\SOFTWARE\UltraVNC\EnhancedArgon2'
    New-Item -Path $key -Force | Out-Null
    Set-ItemProperty $key Certificate $cert.Thumbprint
    $pin = $cert.GetCertHashString([Security.Cryptography.HashAlgorithmName]::SHA256)
    [IO.File]::WriteAllText("$pwd\pin.txt",$pin)
    foreach ($account in 'operator','observer') {
        $start=[Diagnostics.ProcessStartInfo]::new($binary,"-enroll-$account")
        $start.UseShellExecute=$false
        $start.RedirectStandardInput=$true
        $p=[Diagnostics.Process]::Start($start)
        $password=if ($account -eq 'operator') {$env:LAB_SECRET} else {$env:LAB_OBSERVER_SECRET}
        if ($password -cnotmatch '^[a-f0-9]{20}$') {throw 'Missing independently generated disposable credential'}
        $bytes=[Text.Encoding]::ASCII.GetBytes($password)
        try {$p.StandardInput.BaseStream.Write($bytes,0,$bytes.Length)} finally {
            [Array]::Clear($bytes,0,$bytes.Length)
            $p.StandardInput.Close()
        }
        if (!$p.WaitForExit(30000) -or $p.ExitCode -or (Get-ItemProperty $key).$account -notlike '$argon2id$*') {throw "Enrollment failed for $account"}
        Write-Host "PASS enrolled disposable Argon2id verifier for $account"
    }
    if ((Get-ItemProperty $key).operator -eq (Get-ItemProperty $key).observer) {throw 'Verifiers not independent'}
    $svcInstall=Start-Process -FilePath $binary -ArgumentList '-install' -WorkingDirectory $homeDir -PassThru
    if (!$svcInstall.WaitForExit(30000)) { throw 'Service registration did not return' }
    if (!(Get-ServerService)) { throw 'Service registration failed' }
    Start-Service $serviceName
    $until=[datetime]::UtcNow.AddSeconds(65)
    while (!(Test-Listener)) {
        if ([datetime]::UtcNow -gt $until) { throw 'WinVNC listener unavailable after provisioning' }
        Start-Sleep -Milliseconds 350
    }
    Log47 "PASS old WinVNC 1.8.4.8 service PID=$(Assert-Running) listening on 127.0.0.1:$Port"
    return
}

# Inspect only the new installer and its Inno bootstrap child. No global keystrokes.
if (!('UV47UI' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class UV47UI {
    delegate bool Proc(IntPtr hwnd,IntPtr p);
    [DllImport("user32")] static extern bool EnumWindows(Proc cb, IntPtr p);
    [DllImport("user32")] static extern bool EnumChildWindows(IntPtr h,Proc cb, IntPtr p);
    [DllImport("user32")] static extern uint GetWindowThreadProcessId(IntPtr h,out int id);
    [DllImport("user32")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32")] static extern bool IsWindowEnabled(IntPtr h);
    [DllImport("user32")] static extern int GetDlgCtrlID(IntPtr h);
    [DllImport("user32",CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h,StringBuilder b,int max);
    [DllImport("user32",CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h,StringBuilder b,int max);
    [DllImport("user32",CharSet=CharSet.Unicode)] static extern IntPtr SendMessageTimeout(IntPtr h,uint m,IntPtr a,StringBuilder b,uint flags,uint ms,out IntPtr result);
    [DllImport("user32",SetLastError=true)] static extern bool PostMessage(IntPtr h,uint m,IntPtr a,IntPtr b);
    public IntPtr Handle;
    public string Kind,Caption;
    public int Id;
    public static List<UV47UI> Buttons(int[] owners,bool all=false) {
        var list=new List<UV47UI>();
        EnumWindows((w,_p)=>{
            int id; GetWindowThreadProcessId(w,out id);
            if(Array.IndexOf(owners,id)<0 || !IsWindowVisible(w))return true;
            EnumChildWindows(w,(h,_q)=>{
                if(!IsWindowVisible(h)||(!all&&!IsWindowEnabled(h)))return true;
                var cl=new StringBuilder(128); GetClassName(h,cl,128);
                var cls=cl.ToString();
                if(!all&&!cls.EndsWith("Button",StringComparison.OrdinalIgnoreCase))return true;
                var text=new StringBuilder(240);
                IntPtr result;
                if(GetWindowText(h,text,240)==0)
                    SendMessageTimeout(h,13,(IntPtr)240,text,2,1000,out result);
                list.Add(new UV47UI{Handle=h,Kind=cls,Id=GetDlgCtrlID(h),Caption=text.ToString().Replace("&","").Trim()});
                return true;
            },IntPtr.Zero);
            return true;
        },IntPtr.Zero);
        return list;
    }
    public void Click() {
        if(!IsWindowVisible(Handle)||!IsWindowEnabled(Handle)||!PostMessage(Handle,0xF5,IntPtr.Zero,IntPtr.Zero))
            throw new InvalidOperationException("Could not post BM_CLICK");
    }
}
'@
}

function Get-TestButtons { [UV47UI]::Buttons($script:owners) }
function Wait-Button47([string]$Pattern,[int]$Timeout=20,[int]$ControlId=0) {
    $until=[datetime]::UtcNow.AddSeconds($Timeout)
    do {
        $buttons=@(Get-TestButtons)
        $match=@($buttons | Where-Object { $_.Caption -match $Pattern -and (!$ControlId -or $_.Id -eq $ControlId) })
        if ($match.Count -eq 1) { return $match[0] }
        if ($wizard.HasExited) { throw "Wizard exited before $Pattern (exit $($wizard.ExitCode))" }
        Start-Sleep -Milliseconds 200
    } while ([datetime]::UtcNow -lt $until)
    throw "Missing wizard control $Pattern. Found $(($buttons | ForEach-Object { $_.Kind + '#' + $_.Id + ' ' + $_.Caption }) -join ' / ')"
}
$oldPid=Assert-Running
$oldHash=(Get-FileHash $binary).Hash
$before=Read-Settings
$previous=@(Get-ChildItem $env:ProgramData -Directory -Filter $jobPattern | Select-Object -ExpandProperty Name)
$peer=@(Get-PeerPorts)
if ($peer.Count -ne 1) { throw "Require exactly one connected Viewer, found $($peer.Count)" }
$setupPath=(Resolve-Path -LiteralPath $Setup).Path
$start=[datetime]::UtcNow
$wizard=Start-Process -FilePath $setupPath -ArgumentList @('/LANG=zhtw','/SP-','/NORESTART',('/LOG="'+$log+'"')) -PassThru
$script:owners=[int[]]@($wizard.Id)
$timer=[Diagnostics.Stopwatch]::StartNew()
try {
    do {
        $children=@(Get-CimInstance Win32_Process -Filter "ParentProcessId=$($wizard.Id)" | Where-Object Name -like '*.tmp' | Select-Object -ExpandProperty ProcessId)
        if ($children.Count) { $script:owners=[int[]](@($wizard.Id)+$children) }
        $visible=@(Get-TestButtons)
        if ($visible.Caption -match '遠端更新部署') { break }
        Start-Sleep -Milliseconds 300
    } while ($timer.Elapsed.TotalSeconds -lt 35 -and !$wizard.HasExited)
    Log47 "Setup UI owners=$($script:owners -join ',') controls=$($visible.Caption -join ' / ')"
    # The first page is already the mode selector. Never click Next while
    # its radio labels are still being populated.
    Start-Sleep -Milliseconds 600
    (Wait-Button47 '遠端更新部署').Click()
    (Wait-Button47 '開始更新').Click()
    # Inno themes use TNewButton with a runtime control ID, not IDYES.
    # Require the actual bilingual confirmation pair on this wizard only.
    $null=Wait-Button47 '^(否|No)(\s*\(N\))?$' 30
    $yes=Wait-Button47 '^(是|Yes)(\s*\(Y\))?$' 30
    if ($peer[0] -notin @(Get-PeerPorts)) { throw 'Original Viewer disconnected before confirmation' }
    $confirmed=[datetime]::UtcNow
    Log47 "Confirm real wizard update; old service PID=$oldPid, original loopback peer=$($peer[0]); no further clicks"
    $yes.Click()
    $lost=$null
    $stage=$null
    $payload=$null
    $finish=$false
    $watch=[Diagnostics.Stopwatch]::StartNew()
    do {
        if (!$lost -and $peer[0] -notin @(Get-PeerPorts)) {
            $lost=[datetime]::UtcNow
            Log47 "Observed loss of original WinVNC session at +$($watch.ElapsedMilliseconds) ms"
        }
        if (!$stage) {
            $stage=Get-ChildItem $env:ProgramData -Directory -Filter $jobPattern |
                Where-Object { $_.Name -notin $previous -and $_.Name -cmatch '^UltraVNC-RemoteUpdate-[a-f0-9]{32}$' } |
                Select-Object -First 1 -ExpandProperty FullName
        }
        if ($stage) {
            if (!$payload -and (Test-Path "$stage\QUEUED.state") -and (Test-Path "$stage\remote-assets\payload.json")) {
                $payload=Get-Content "$stage\remote-assets\payload.json" -Raw | ConvertFrom-Json
            }
            if (Test-Path "$stage\FAILED.state") { throw 'Background worker reported FAILED' }
            if (Test-Path "$stage\READY.state") { break }
        }
        if ($watch.Elapsed.TotalSeconds -gt 180) { throw 'Remote update did not reach READY in time' }
        if (!$stage -and $watch.Elapsed.TotalSeconds -gt 10 -and @((Get-TestButtons).Caption -match '返回安裝選項').Count) {
            # Only observe the extracted, pinned script. The actual installer must start the update itself.
            throw 'Remote wizard could not start worker'
        }
        Start-Sleep -Milliseconds 150
    } while ($true)
    $ready=([IO.FileInfo]"$stage\READY.state").LastWriteTimeUtc
    if (!$lost -or $lost -ge $ready) { throw 'Could not prove original connection ended before READY' }
    $newPid=Assert-Running
    if ($newPid -eq $oldPid -or !(Test-Listener)) { throw 'Updated service process/listener did not restart' }
    $phases=@('QUEUED','STAGING','STOPPING','INSTALLING','STARTING','READY')
    $times=[ordered]@{}
    foreach ($step in $phases) {
        $path=Get-Item "$stage\$step.state"
        $times[$step]=$path.LastWriteTimeUtc.ToString('o')
        Log47 "$step $($times[$step])"
    }
    if ($payload.Count -ne 15) { throw 'Did not capture the complete staged manifest' }
    foreach ($file in $payload) {
        if ($file.Path -notmatch '^(languages\\)?[A-Za-z0-9_.-]+\.(exe|dll|ps1)$' -or
            (Get-FileHash -LiteralPath (Join-Path $homeDir $file.Path)).Hash -ne $file.Hash) {
            throw "Installed payload mismatch: $($file.Path)"
        }
    }
    $backup=Join-Path $homeDir ('update-backup-'+(Split-Path $stage -Leaf).Substring(22))
    if ((Get-FileHash "$backup\winvnc.exe").Hash -ne $oldHash -or !(Test-Path "$backup\update.log")) { throw 'Invalid backup or transcript' }
    $after=Read-Settings
    $keys=@('LoopbackOnly','AllowLoopback','AuthRequired','PortNumber','FileTransferRoot','FileTransferEnabled','FileTransferTimeout','passwd')
    foreach ($key in $keys) {
        if (!$before[$key] -or $before[$key] -cne $after[$key]) { throw "Setting changed: $key" }
    }
    if ((Get-Version47 $binary) -ne '1.8.4.8') { throw 'Updated WinVNC version mismatch' }
    if (Get-ScheduledTask -TaskName (Split-Path $stage -Leaf) -ErrorAction SilentlyContinue) { throw 'Update task still registered' }
    $uiWait=[Diagnostics.Stopwatch]::StartNew()
    while (!$wizard.HasExited -and $uiWait.Elapsed.TotalSeconds -lt 18) {
        $ui=@((Get-TestButtons).Caption)
        if ($ui -match '^完成') { $finish=$true }
        if ($ui -match '^返回安裝選項') { throw 'Wizard reports failure despite service restart' }
        Start-Sleep -Milliseconds 300
    }
    if (!$wizard.HasExited) { throw "Wizard still needs attention: $($ui -join ' / ')" }
    if (!(Select-String -LiteralPath $log -SimpleMatch 'Remote update READY. Closing the completed wizard.' -Quiet)) {
        throw 'Could not verify READY-triggered automatic wizard exit'
    }
    [ordered]@{
        originalPid=$oldPid; updatedPid=$newPid; originalVersion='1.8.4.8'; updatedVersion=(Get-Version47 $binary)
        start=$start.ToString('o'); confirmed=$confirmed.ToString('o'); disconnected=$lost.ToString('o')
        phases=$times; filesVerified=$payload.Count; settingsPreserved=$keys.Count; backupVerified=$true
        wizardExited=$wizard.HasExited; finishButton=$finish; additionalClicks=0
    } | ConvertTo-Json -Depth 4 | Set-Content -Encoding utf8 $report
    Log47 "PASS WinVNC 1.8.4.8 service PID=$newPid, 15 hashes, old backup and settings verified. Wizard exited=$($wizard.HasExited), Finish visible=$finish, clicks after confirmation=0"
} catch {
    Log47 "Wizard diagnostics (no input): $(([UV47UI]::Buttons($script:owners,$true).Caption | Where-Object {$_}) -join ' / ')"
    if (Test-Path $log) { Get-Content $log -Tail 18 }
    Log47 "Test service: $((Get-ServerService).PathName)"
    $scripts=@(Get-ChildItem -LiteralPath $env:TEMP -Filter 'is-*.tmp' -Directory | ForEach-Object { Join-Path $_.FullName 'Remote-Update.ps1' } | Where-Object {Test-Path -LiteralPath $_})
    foreach ($script in $scripts) {
        Log47 "Checking staged worker syntax, target and hashes only"
        $env:CHECK_SCRIPT=$script
        & "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command {
            $ErrorActionPreference='Stop'
            $p=$env:CHECK_SCRIPT
            $tokens=$null; $parseErrors=$null
            $ast=[Management.Automation.Language.Parser]::ParseFile($p,[ref]$tokens,[ref]$parseErrors)
            if ($parseErrors) { $parseErrors | ForEach-Object {Write-Output $_.Message}; exit 1 }
            $env:PSModulePath=Join-Path $PSHOME 'Modules'
            foreach ($fn in $ast.EndBlock.Statements) {
                if ($fn -is [Management.Automation.Language.FunctionDefinitionAst] -and $fn.Name -in 'Get-UpdateTarget','Read-UpdateManifest') {
                    . ([scriptblock]::Create($fn.Extent.Text))
                }
            }
            $target=Get-UpdateTarget
            Write-Output $target.Executable
            $manifest=Read-UpdateManifest (Join-Path (Split-Path $p) 'remote-assets')
            Write-Output "Checked $($manifest.Count) assets"
            Get-Command New-ScheduledTaskAction,New-ScheduledTaskPrincipal,Register-ScheduledTask | Select-Object Name,Source
        }
    }
    $logs=@(Get-ChildItem "$homeDir\update-backup-*\update.log","$env:ProgramData\UltraVNC-RemoteUpdate-*\update.log" -ErrorAction SilentlyContinue)
    foreach ($item in $logs) { Get-Content $item.FullName -Tail 17 }
    throw
}
