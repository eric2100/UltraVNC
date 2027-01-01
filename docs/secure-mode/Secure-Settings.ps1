[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('Server','Viewer')][string]$Mode,
    [string]$InstallDirectory=$PSScriptRoot,
    [switch]$TraditionalChinese,
    [switch]$SelfTest
)
$ErrorActionPreference='Stop'
if ($SelfTest -and ($env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or $env:GITHUB_REPOSITORY -ne 'eric2100/UltraVNC' -or $env:GITHUB_ACTIONS -ne 'true')) {
    throw 'SelfTest is for the isolated CI runner only.'
}
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
function T([string]$zh,[string]$en) { if ($TraditionalChinese) { $zh } else { $en } }
$serverMode=$Mode -eq 'Server'
$localExecutable=Join-Path $InstallDirectory $(if ($serverMode) {'winvnc.exe'} else {'vncviewer.exe'})
$principal=[Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
$admin=$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if ($serverMode -and !$admin -and !$SelfTest) {
    # UAC is requested only after an explicit launch of Server Settings.
    # Do not make the Viewer or its credentials run as administrator.
    $path=(Resolve-Path -LiteralPath $PSCommandPath).Path
    $dir=(Resolve-Path -LiteralPath $InstallDirectory).Path
    $language=if($TraditionalChinese){' -TraditionalChinese'}else{''}
    $args='-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "'+$path+'" -Mode Server -InstallDirectory "'+$dir+'"'+$language
    Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $args -Verb RunAs
    return
}
[Windows.Forms.Application]::EnableVisualStyles()
$form=[Windows.Forms.Form]::new()
$form.Text=T 'UltraVNC 流浪翰版：安全模式' 'UltraVNC Enhanced: secure mode'
$form.StartPosition='CenterScreen'
$form.AutoScaleMode='Dpi'
$form.ClientSize=[Drawing.Size]::new(650,415)
$form.MinimumSize=$form.Size
$form.MaximizeBox=$false
$form.Font=[Drawing.Font]::new('Segoe UI',10)
$table=[Windows.Forms.TableLayoutPanel]::new()
$table.Dock='Fill'; $table.Padding=[Windows.Forms.Padding]::new(14)
$table.ColumnCount=2; $table.RowCount=0; $table.AutoScroll=$true
[void]$table.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new([Windows.Forms.SizeType]::Absolute,170))
[void]$table.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new([Windows.Forms.SizeType]::Percent,100))
$form.Controls.Add($table)
function Add-Row([string]$label,[Windows.Forms.Control]$control) {
    $row=$table.RowCount; $table.RowCount++
    [void]$table.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::AutoSize))
    if ($label) {
        $caption=[Windows.Forms.Label]::new();$caption.Text=$label;$caption.AutoSize=$true;$caption.Dock='Fill';$caption.TextAlign='MiddleLeft'
        $table.Controls.Add($caption,0,$row);$table.Controls.Add($control,1,$row)
    } else {$table.Controls.Add($control,0,$row);$table.SetColumnSpan($control,2)}
    $control.Margin=[Windows.Forms.Padding]::new(3,6,3,6)
    $control.Dock='Fill'
}
function Add-Label([string]$text) {
    $label=[Windows.Forms.Label]::new(); $label.Text=$text; $label.AutoSize=$true
    $label.MaximumSize=[Drawing.Size]::new(605,0); Add-Row '' $label
}
function New-Text([int]$max,[switch]$secret,[switch]$readOnly) {
    $field=[Windows.Forms.TextBox]::new();$field.MaxLength=$max;$field.UseSystemPasswordChar=$secret;$field.ReadOnly=$readOnly
    $field
}
if ($serverMode) {
    Add-Label (T '在伺服器本機設定安全模式。先停止 WinVNC，驗證後自行啟動；不會自動重新啟動、改寫舊式 VNC 密碼或降低驗證強度。' 'Configure at the local server console. Stop WinVNC first and start it manually after checking. This never restarts the server, overwrites legacy passwords or silently downgrades security.')
    $certs=[Windows.Forms.ComboBox]::new();$certs.DropDownStyle='DropDownList';$certs.DisplayMember='Name'
    $pin=New-Text 64 -readOnly
    $account=[Windows.Forms.ComboBox]::new();$account.DropDownStyle='DropDownList';[void]$account.Items.Add('operator');[void]$account.Items.Add('observer');$account.SelectedIndex=0
    $password=New-Text 128 -secret;$repeat=New-Text 128 -secret
    Add-Row (T '伺服器憑證' 'Server certificate') $certs
    Add-Row (T 'Viewer SHA-256 指紋' 'Viewer SHA-256 pin') $pin
    Add-Row (T '帳號' 'Account') $account
    Add-Row (T '新密碼' 'New password') $password
    Add-Row (T '再次輸入密碼' 'Confirm password') $repeat
    Add-Label (T 'operator 可操作；observer 唯讀。密碼須為 12–128 個可列印 ASCII 字元（不含空格）。指紋請經可信管道另行交給 Viewer。此模式未驗證 CA 信任鏈或憑證撤銷。' 'operator can control; observer is view-only. Passwords: 12–128 printable ASCII characters without spaces. Deliver the pin through a trusted channel. CA trust and certificate revocation are not checked.')
    $certs.add_SelectedIndexChanged({$pin.Text=$certs.SelectedItem.Pin})
    if ($SelfTest) {
        [void]$certs.Items.Add([pscustomobject]@{Name='Test-only certificate';Thumbprint=('A'*40);Pin=('B'*64)})
    } else {
        foreach($cert in Get-ChildItem Cert:\LocalMachine\My | Where-Object {$_.HasPrivateKey -and $_.NotBefore -le (Get-Date) -and $_.NotAfter -gt (Get-Date)}) {
            $sha=[Security.Cryptography.SHA256]::Create()
            try {$digest=[BitConverter]::ToString($sha.ComputeHash($cert.RawData)).Replace('-','')}finally{$sha.Dispose()}
            [void]$certs.Items.Add([pscustomobject]@{Name=($cert.Subject+' — '+$cert.Thumbprint);Thumbprint=$cert.Thumbprint;Pin=$digest})
        }
    }
    if ($certs.Items.Count) {$certs.SelectedIndex=0}
    $action=[Windows.Forms.Button]::new();$action.Text=T '儲存安全設定（需本機重啟）' 'Save secure settings (local restart needed)';$action.AutoSize=$true
    Add-Row '' $action
    $action.add_Click({
        if ($SelfTest) {throw 'SelfTest cannot enroll a password'}
        try {
            if (!$certs.SelectedItem) {throw (T '請先在電腦憑證庫匯入有效的伺服器憑證。' 'Import a valid server certificate into the computer store first.')}
            if (Get-Process -Name winvnc -ErrorAction SilentlyContinue) {throw (T 'WinVNC 仍在執行。請在本機停止程式與服務，勿從唯一的遠端連線操作。' 'WinVNC is still running. Stop it locally; never switch modes over your only remote session.')}
            if ($password.Text -cne $repeat.Text -or $password.Text -cnotmatch '^[!-~]{12,128}$') {throw (T '密碼不相符或格式不正確。' 'Passwords do not match or have an invalid format.')}
            $confirm=T '儲存後，下次啟動會要求 Argon2id 和指定憑證，原傳統密碼不再自動使用。確認已準備妥當？' 'On the next start, Argon2id and the selected certificate are required, without legacy fallback. Ready to save?'
            if ([Windows.Forms.MessageBox]::Show($form,$confirm,$form.Text,'YesNo','Warning') -ne 'Yes') {return}
            $pw=[Security.SecureString]::new()
            try {
                foreach($ch in $password.Text.ToCharArray()) {$pw.AppendChar($ch)}
                $pw.MakeReadOnly(); $password.Clear(); $repeat.Clear()
                & (Join-Path $PSScriptRoot 'Set-SecureServer.ps1') -Server $localExecutable -Thumbprint $certs.SelectedItem.Thumbprint -Account $account.SelectedItem -Password $pw | Out-Null
            }finally{$pw.Dispose()}
            [void][Windows.Forms.MessageBox]::Show($form,(T '安全設定已儲存。請透過本機主控台啟動服務並確認連線。' 'Secure settings saved. Start the service at the local console and verify connectivity.'),$form.Text)
        }catch{[void][Windows.Forms.MessageBox]::Show($form,$_.Exception.Message,$form.Text,'OK','Error')}
        finally {$password.Clear(); $repeat.Clear()}
    })
} else {
    Add-Label (T '使用指定 TLS 憑證指紋啟動 Viewer。僅允許安全登入，不會自動退回傳統模式；帳號密碼由 Viewer 另行詢問，不儲存於此工具。' 'Start Viewer with the exact TLS certificate pin. Secure login only, without silent legacy fallback. Viewer asks for credentials separately; this tool does not save them.')
    $endpoint=New-Text 260;$pin=New-Text 64
    Add-Row (T '伺服器位址（主機::連接埠）' 'Server (host::port)') $endpoint
    Add-Row (T 'TLS 憑證 SHA-256 指紋' 'TLS certificate SHA-256 pin') $pin
    Add-Label (T '請經可信管道向管理員取得 64 碼十六進位指紋。此模式未驗證 CA 信任鏈或憑證撤銷；若指紋不符，請向管理員確認，不要改用傳統登入。' 'Obtain the 64-character hexadecimal pin from your administrator through a trusted channel. CA trust and revocation are not checked. Stop on a mismatch; do not switch to legacy login.')
    $action=[Windows.Forms.Button]::new();$action.Text=T '安全連線' 'Secure connect';$action.AutoSize=$true
    Add-Row '' $action
    $action.add_Click({
        if ($SelfTest) {throw 'SelfTest cannot start a connection'}
        try { & (Join-Path $PSScriptRoot 'Start-SecureViewer.ps1') -Viewer $localExecutable -Endpoint $endpoint.Text.Trim() -Pin $pin.Text.Trim() }
        catch {[void][Windows.Forms.MessageBox]::Show($form,$_.Exception.Message,$form.Text,'OK','Error')}
    })
    $form.AcceptButton=$action
}
try {
    if ($SelfTest) {
        $form.CreateControl();$form.PerformLayout()
        if ($serverMode -and (!$password.UseSystemPasswordChar -or !$repeat.UseSystemPasswordChar -or !$pin.ReadOnly -or $pin.Text -ne ('B'*64) -or $account.Items.Count -ne 2)) {throw 'Server control invariants'}
        if (!$serverMode -and ($pin.MaxLength -ne 64 -or $form.AcceptButton -ne $action)) {throw 'Viewer control invariants'}
        Write-Host "PASS $Mode UI creation, control constraints and localization (no settings written)"
    } else {[void]$form.ShowDialog()}
} finally {$form.Dispose()}
