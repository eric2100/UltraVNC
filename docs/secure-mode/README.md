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

兩台獨立 Windows 主機以臨時憑證、拋棄式帳號和實際 Viewer、WinVNC 服務驗證。安全登入成功、指紋錯誤拒絕、密碼錯誤拒絕、僅傳統模式時拒絕降級、兩端手動還原傳統登入成功。原始測試程式直接呼叫註冊與連線介面；另在 [observer 雙機權限測試](https://github.com/eric2100/UltraVNC/actions/runs/53176488598) 與 [擴充剪貼簿及檔案指令](https://github.com/eric2100/UltraVNC/actions/runs/53177210688) 中，使用原候選安裝包實際驗證 operator 可操作且 observer 的鍵鼠／剪貼簿寫入／建立目錄遭伺服器拒絕，畫面仍可取得；這不代表 observer 無法讀取伺服器剪貼簿，也未驗證所有其他 RFB 擴充。

[完整 GUI 候選建置](https://github.com/eric2100/UltraVNC/actions/runs/53177501171)（原始碼 `3bad686c6528b6ee63ddede938a2da2435bb7669`）的 Server/Viewer 編譯、各自安裝、18 個更新資產 SHA-256、繁中／英文表單自測及更新頻道驗證均通過。[測試安裝包 artifact](https://github.com/eric2100/UltraVNC/actions/runs/53177501171/artifacts/18417700564) ZIP SHA-256：`767f581655fc751c841e82808fb34ce857bd184803c3e394b8db932449328f99`。

[兩台 Windows Server 2025 完整候選驗收](https://github.com/eric2100/UltraVNC/actions/runs/53178350664) 兩個工作均通過，驗證已安裝的密碼設定腳本可註冊 20 字元 operator 及 128 字元 observer；以已安裝的指紋啟動腳本開啟實際 Viewer 原生登入視窗，驗證 128 字元上限、停用儲存密碼控制，登入成功且取得桌面。operator 鍵鼠、剪貼簿與目錄建立正對照通過，observer 以直接 RFB 命令嘗試仍無法寫入，前後各取得 3,145,728 bytes framebuffer；錯誤密碼、錯誤 pin、禁止降級、手動傳統模式登入均重測通過。Server 圖形視窗自測及其實際註冊腳本通過，但尚未模擬圖形視窗點儲存、系統 UAC 的完整手動操作；也未實測實體 Windows 工作站。腳本的舊版檢查只用於避免選錯檔案，不能驗證程式來源。

若在隔離實驗室缺少憑證，可在 Server 的系統管理員 PowerShell 先執行以下指令，自行替換測試機名稱。請妥善保護私鑰。
```powershell
$cert = New-SelfSignedCertificate -DnsName 'server.example.org' -CertStoreLocation Cert:\LocalMachine\My -KeyAlgorithm RSA -KeyLength 2048 -KeySpec KeyExchange -Provider 'Microsoft RSA SChannel Cryptographic Provider'
$cert.Thumbprint
```

## 尚未完成的安全發布條件

- 憑證 pin 模式確認精確 SHA-256 指紋與有效期間，與 CA 信任鏈及撤銷查核是不同的政策。若需企業 CA，可另外提供明確的 CA + pin 嚴格模式；現有自簽憑證模式不應被默默撤回。
- 自動更新會限制 GitHub HTTPS 下載來源、核對大小與發行資產 digest，但 digest 亦由相同發行來源提供，不能取代獨立信任的程式簽章。正式版應建立可信的 Authenticode 或簽署更新清單政策，再測試拒收未知或撤銷簽章。
- 目前更新選擇器比較 canonical tag（基礎、正式／開發、修訂版）；手動遠端更新程式目前僅由 PE 數值版本比較官方基礎號，仍須增加自製修訂與安全功能相容性守門，才能防止不支援 Argon2id 的舊安裝程式覆蓋現有安全設定。
- 所有實驗都在隔離環境，不將測試候選視為已簽署、可正式部署的版本。
