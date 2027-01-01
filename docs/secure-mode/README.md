# 流浪翰版 Argon2id 測試模式

僅適用本分支的 x64 測試程式。舊版會忽略新設定，請勿混用。先在隔離電腦測試，保留本機主控台。不要在唯一的遠端連線中切換。

1. 先用傳統模式安裝本分支的 Server，沿用原有設定。請勿同時啟用 MS-Logon 或強制 SASL 通道繫結。請使用電腦憑證庫中具伺服器驗證用途、WinVNC 可讀取私鑰的有效憑證。
2. 在本機停止 Server，以系統管理員開啟 64 位元 PowerShell，執行下方設定指令。輸入新的獨立密碼。若要另設唯讀帳號，再加上 -Account observer 執行一次。成功後在本機重新啟動服務。
3. 經可信管道交付輸出的 64 碼 SHA-256 指紋。Viewer 要用下方啟動指令，帳號輸入 operator 或 observer。此模式以指定憑證及其有效期間驗證 Server，沒有 CA 信任鏈或撤銷檢查。換證需同步更新指紋。直接執行 Viewer 仍是傳統模式。

```powershell
.\Set-SecureServer.ps1 -Server 'C:\Program Files\uvnc\UltraVNC\winvnc.exe' -Thumbprint '請換成電腦憑證庫中的40碼憑證指紋'
.\Start-SecureViewer.ps1 -Viewer 'C:\Program Files\uvnc\UltraVNC\vncviewer.exe' -Endpoint 'server.example.org::5900' -Pin '請換成64碼指紋'
```

安全模式限制為 VeNCrypt X509-Plain，使用 libsodium Argon2id，64 MiB、3 次迭代。密碼驗證資料存於 HKLM\SOFTWARE\UltraVNC\EnhancedArgon2。每個 Server 程序載入一次。請限制登錄機碼存取權並保護安裝目錄。原有傳統密碼仍保留。若需手動還原，先在本機停止服務、備份此機碼，再由管理員將此機碼重新命名，確認原傳統密碼有效後重啟。不要將未支援此模式的版本覆蓋安裝。

## 繁體中文圖形設定工具（候選版）

新候選安裝程式依 Server、Viewer 元件建立各自的開始功能表捷徑「UltraVNC 安全模式伺服器設定」及「UltraVNC 安全連線」。也可直接執行以下指令：

```powershell
.\Secure-Settings.ps1 -Mode Server -TraditionalChinese
.\Secure-Settings.ps1 -Mode Viewer -TraditionalChinese
```

若腳本放在安裝目錄以外，請加上 `-InstallDirectory` 指向實際安全版程式目錄。Server 視窗需要本機系統管理員權限，要求先停止 WinVNC，選擇有效憑證、帳號並雙重確認新密碼；顯示對應 SHA-256 指紋，不自動重新啟動。Viewer 視窗以指定憑證指紋啟動安全版 Viewer，帳密由 Viewer 自行詢問，不儲存密碼。不會自動生成憑證或回退傳統模式。CA 信任鏈和撤銷檢查仍未實作；請按照原先方式驗證指紋來源。

## 測試資料

[安裝包建置](https://github.com/eric2100/UltraVNC/actions/runs/53123509926) · [Windows Server 2025 雙機登入](https://github.com/eric2100/UltraVNC/actions/runs/53124514970)

兩台獨立 Windows 主機以臨時憑證、拋棄式帳號和實際 Viewer、WinVNC 服務驗證。安全登入成功、指紋錯誤拒絕、密碼錯誤拒絕、僅傳統模式時拒絕降級、兩端手動還原傳統登入成功。測試程式直接呼叫註冊與連線介面，未涵蓋此處的互動腳本或 observer 權限。腳本的舊版檢查只用於避免選錯檔案，不能驗證程式來源。

若在隔離實驗室缺少憑證，可在 Server 的系統管理員 PowerShell 先執行以下指令，自行替換測試機名稱。請妥善保護私鑰。
```powershell
$cert = New-SelfSignedCertificate -DnsName 'server.example.org' -CertStoreLocation Cert:\LocalMachine\My -KeyAlgorithm RSA -KeyLength 2048 -KeySpec KeyExchange -Provider 'Microsoft RSA SChannel Cryptographic Provider'
$cert.Thumbprint
```
