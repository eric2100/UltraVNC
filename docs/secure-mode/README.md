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
