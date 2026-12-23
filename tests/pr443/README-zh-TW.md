# UltraVNC PR #443 批次傳檔回歸測試

**先跑 Flat，再跑 One，最後跑 Middle90。** 這三輪分別回答「原始大量多選是否斷線」、「拒絕後能否收到下一檔」及「相同拒絕發生在 90 MiB 中途時能否完成」。上傳與下載各做一次，再換 Viewer 版本重做。其餘案例見下表。

本工具提供資料、故障條件及檔案比對。請在專用 Windows 測試機或 VM 的 UltraVNC Viewer 圖形介面操作傳輸。腳本沒有遠端登入、連線、安裝、改權限或推送功能。只用合成資料。實機結果請填入 RESULTS-EN.md。本機測試證據見 LOCAL-CHECKS.txt。

## 1　準備兩端

- V 是 Viewer，S 是 Server。Upload 為 V → S，Download 為 S → V。兩輪固定同一個 S、同一網路、帳號、傳輸根目錄、壓縮、加密、語系與設定，只換 V。建議兩個 Viewer 都用相同工具鏈與 x64 Release 組態。記下實際執行檔路徑及 SHA-256，避免執行到舊捷徑。
- Before 使用 **0437b5fc804c6eb93f8c570a3090710e573c07f8**（本次 PR 的共同基底）。After 使用 **d410a66ec725605682a27ae4978960cf9092af80**。壓縮包不含執行檔。若測到其他版本，請按實際版本記錄。
- 兩端完整解壓縮至專用短路徑，例如 C:\U443。使用一般使用者可寫入、已允許測試傳檔的本機 NTFS 目錄。若測試根目錄不同，替換下列路徑。每端建議至少留 2 GB，保留多輪結果時另加空間。不要用正式主機、同步資料夾、網路磁碟或連結目錄。
- 目標為 Windows PowerShell 5.1 或 PowerShell 7。可先在文字編輯器查看腳本。若執行原則阻擋，依測試機管理規範處理，無需變更全機執行原則。保留 Manifest.csv 原始位元組，請勿用 Excel 另存。
- 在兩台測試機各開一個 PowerShell，執行下列命令。New 只接受不存在的目錄。若已成功產生，直接重跑 Verify 即可。自測約需 220 MiB 暫存空間，自動清理自己的暫存目錄。

```powershell
Set-Location C:\U443
.\SelfTest.ps1
# 最後應顯示 PASS。中段的 MISMATCH 是刻意設計的反例。
.\UVNC443.ps1 New .\Payload
.\UVNC443.ps1 Verify .\Payload -Case Folder
.\UVNC443.ps1 Verify .\Payload\Flat -Case Flat
$PSVersionTable.PSVersion
# 依實際路徑選用
# Get-FileHash -Algorithm SHA256 -LiteralPath 'C:\Lab\Before\vncviewer.exe'
```

Windows 自測會多做暫存檔鎖、來源檔鎖、區段讀取鎖與解除後複查。若鎖定自測失敗，請記錄錯誤，故障案例列為 BLOCKED。正常傳輸仍可獨立測試。New 會逐檔讀回驗證。若某個執行環境產生的位元組不同，請停止使用該份資料，將通過驗證的 Payload 透過獨立管道複製到該端並重跑 Verify。

## 2　原始大量多選情境

1. 先用 Before。接收端建立一個全新的空目錄。每輪更換名稱，例如 B-U-Flat-01、B-D-Flat-01、A-U-Flat-01、A-D-Flat-01。B 代表 Before，A 代表 After。下例為修正前上傳，在 S 執行。

```powershell
Set-Location C:\U443
New-Item -ItemType Directory -Path .\B-U-Flat-01
```

2. V 開啟檔案傳輸視窗。來源端進入 Payload\Flat，按名稱遞增排列，點第一個檔再按住 Shift 點最後一個。確認一次選取 **1,024 個個別檔案**，從 0001 到 1024，排除上層目錄。目的端進入剛建立的空目錄。按一次 Upload。不要選取 Flat 資料夾本身。
3. 記錄開始與結束時間、畫面計數、最後完整檔名、停留位置及訊息。若進度停滯，先記錄等待秒數及桌面反應。建議連續 60 秒無進度時標為 STALL 待查，另記是否出現明確斷線訊息。在傳輸停止後於 S 執行下列命令。

```powershell
.\UVNC443.ps1 Verify .\B-U-Flat-01 -Case Flat -OutFile .\B-U-Flat-01.json
$LASTEXITCODE
```

4. 驗收要求為 1,024/1,024、94,371,840 bytes、0 差異，且同一連線仍可操作。接著按下方「連線複查」測試。下載時改由 S 的 Payload\Flat 選取同批資料，在 V 建立空目錄並比對，按 Download。建議每種組合重複三輪，分別記錄成功次數與總次數。
5. 換 After 重做。原問題尚無固定檔數或容量門檻。兩版均通過應填「原始斷線未重現」，不能據此判定根因。

**連線複查**　每一輪結束後先驗證桌面可更新並能操作測試視窗，重新整理傳檔清單，再於同一連線同方向單獨傳 0001-data.bin 到另一個新空目錄。接收端執行下列命令，路徑依輪次更換。重連後成功須另記，不能計入原連線成功。

```powershell
.\UVNC443.ps1 Verify .\B-U-Flat-01-Probe -Case Probe
```

## 3　測試矩陣

每一列都要分 Before 與 After。除 Folder 外，來源均在 Payload\Flat，數字為檔名前四碼，範圍含頭尾。先用未上鎖的同一選取範圍做對照，使用相同 Case 加上 -Control。再用新空目錄測故障，驗證時拿掉 -Control。接收端在傳輸停止、鎖已釋放後執行 Verify。

| Case | 方向 | 一次選取 | 應觀察的結果 |
|---|---|---|---|
| Flat | 雙向 | 0001–1024 | 無拒絕。含 93 個中文檔名、224 個含空格檔名及 2 個空檔，類別有重疊 |
| One | 雙向 | 0001–0003 | 拒絕 0002。0001 與緊接的 0003 均須完整 |
| Many | 雙向 | 0001–0010 | 連續拒絕 0002–0009。僅 0001 與 0010 到達 |
| Middle90 | 雙向 | 0001–1024 | 僅拒絕 0512。0513、1024 及其餘檔案完整，共 1,023 檔、94,306,304 bytes |
| Many | 上傳，另跑 | 0001–0010 | 在 V 端讓來源連續開啟失敗。確認計數持續推進並送達 0010 |
| Read | 上傳 | 1021–1023 | 1022 開啟成功後讀取失敗。1021、1023 完整，失敗檔不得以完成品出現 |
| Empty | 雙向 | 1017–1020 | 1018 與 1019 皆為 0 bytes，1020 正常接續，共 4 檔 |
| Cancel | 雙向 | 1021–1024 | 1022 進行中按 Stop。只留下完整 1021，再用新空目錄重試全部 4 檔 |
| Folder | 雙向 | 從上一層只選 Payload 資料夾 | 完成解壓後比對接收端的 Payload，含 Flat 及 Tree，共 1,029 檔、94,461,953 bytes |

### 3.1　伺服器拒絕與連續開啟失敗

先讓 Viewer 顯示兩端清單並選好檔案，尚未開始傳輸時，在指定機器的另一個 PowerShell 啟動鎖定。**看到 ARMED 才開始**，保持視窗開啟，傳輸停止後按 Enter 解除。以下為分開執行的例子，接收目錄均需事先建立且為空。切換案例時也要改選取範圍、Case 與目錄名稱。

**上傳拒絕**　在 S 的新空接收目錄鎖住伺服器實際要開啟的暫存名，例如 !UVNCPFT-0002-data.bin。工具只建立本輪專用占位檔，關閉控制代碼時自動移除。完成後仍有暫存檔時先保留證據。

```powershell
# S，啟動鎖後由 V 上傳 0001–0003。結束後在這個視窗按 Enter。
.\UVNC443.ps1 DeclineUpload .\A-U-One-01 -Case One
.\UVNC443.ps1 Verify .\A-U-One-01 -Case One -OutFile .\A-U-One-01.json
```

**下載拒絕**　在 S 鎖住來源，令伺服器無法開啟中間檔。若選取後重新整理導致檔案消失或未排入佇列，本輪無法證明處理過拒絕回覆。請重新準備。

```powershell
# S，等待 ARMED 後由 V 下載 0001–0003
.\UVNC443.ps1 BlockSource .\Payload\Flat -Case One
# V，傳輸結束後驗證
.\UVNC443.ps1 Verify .\A-D-One-01 -Case One -OutFile .\A-D-One-01.json
```

重做上述兩組，分別替換為 **Many** 與 **Middle90**。若有測試版診斷紀錄，確認上傳收到 rfbFileAcceptHeader 或下載收到 rfbFileHeader，失敗大小欄位為 0xFFFFFFFF，並記下下一筆是否被處理。只按本機覆寫對話框的「否」可能直接從選取清單略過檔案，無法驗證這個修正。沒有拒絕證據時，分開記錄檔案結果與觸發是否確認。

**上傳來源開啟失敗**　另開一輪。在 V 執行下列鎖定，從 V 上傳 0001–0010，於 S 執行比對。這一輪走 OfferNextFile 的本機錯誤路徑。八次連續失敗可觀察功能行為，無法量測堆疊深度。

```powershell
# V
.\UVNC443.ps1 BlockSource .\Payload\Flat -Case Many
# S
.\UVNC443.ps1 Verify .\A-U-Open-01 -Case Many -OutFile .\A-U-Open-01.json
```

### 3.2　開啟成功後讀取失敗與空檔

在 V 鎖定 16 MiB 的 1022-read.bin 中，從偏移 8 MiB 開始的 64 KiB。工具會用另一個控制代碼確認可開啟、能讀第一個位元組，且讀取鎖定範圍出現 Windows 錯誤 33。未顯示 ARMED 便停止本案例。這個前測僅證明鎖有效。

```powershell
# V，看到 ARMED 後上傳 1021–1023
.\UVNC443.ps1 ReadError .\Payload\Flat -Case Read
# S，待停止且解除鎖定後執行
.\UVNC443.ps1 Verify .\A-U-Read-01 -Case Read -OutFile .\A-U-Read-01.json
```

觀察 1022 是否先有進度再失敗、是否誤報完成、是否出現截斷的最終檔案，以及 1023 是否完整送達。有偵錯環境時記錄 SendFileChunk 中 ReadFile 回傳值、讀取位元組數及錯誤碼，並追蹤 FinishFileSending 的 abort 或 EOF 分支。無診斷證據時將 API 結果填為 unconfirmed。解除鎖定後可換新目錄重傳並用 -Case Read -Control 驗證全部三檔。

另跑 **Empty**，選取 1017–1020，雙向均不加鎖。成功讀取 0 bytes 應正常結束。下列命令驗證空檔和後續檔案。檔案比對無法檢視 EOF 標頭未使用欄位的值。

```powershell
.\UVNC443.ps1 Verify .\A-U-Empty-01 -Case Empty
```

### 3.3　一般取消與重試

雙向各選 1021–1024，確認 1021 已完成、1022 進度開始且尚未完成時，按一次 **Stop（停止）**。記錄停止時間、檔名、是否仍傳 1023 或 1024。Forced Stop 與 Forced Close 會呼叫 closesocket，不能用於判定一般取消後能否維持連線。若來不及按，請重新測試，該輪填 INCONCLUSIVE。檢查桌面與 Probe，再用同一連線將四檔重新傳至另一個空目錄。

```powershell
.\UVNC443.ps1 Verify .\A-U-Stop-01 -Case Cancel -OutFile .\A-U-Stop-01.json
.\UVNC443.ps1 Verify .\A-U-Retry-01 -Case Cancel -Control -OutFile .\A-U-Retry-01.json
```

### 3.4　整個資料夾

在來源選取 Payload 這一個資料夾，接收端選全新的空父目錄。等解壓、重新整理都結束後，確認父目錄無殘留封裝檔，再對裡面的 Payload 比對。Tree 含多層中文、空格及不同路徑的同名檔案。這條路徑可能先封裝為 ZIP，需與個別檔案多選分開報告。

```powershell
.\UVNC443.ps1 Verify .\A-D-Folder-01\Payload -Case Folder -OutFile .\A-D-Folder-01.json
```

## 4　判讀與保留證據

- Verify 嚴格比對相對路徑、大小寫、資料夾、檔案長度及 SHA-256。沒有比對時間戳、ACL 或替代資料流。MATCH 只表示本輪檔案符合指定條件。One、Many、Middle90、Read、Cancel 有明確預期缺檔，-Control 會改為要求選取檔案全部到齊。
- 結束碼 0 表示命令成功，1 表示清單有差異，2 表示執行或設定錯誤。參數繫結或 PowerShell 啟動失敗也可能由宿主回傳其他值，請同時看輸出。JSON 必須為檢查目錄外的新檔名，主控台最多列出前 15 筆差異。
- Missing 是缺檔，UnexpectedDelivery 是原本不應到達的檔案，SHA256 是同長度內容變動，Size 是長度不符，Unreadable 是無法讀取，Partial 是殘留的 !UVNCPFT- 暫存檔，Extra 是額外檔案。目錄缺漏與多出也分開列出。若取消時仍有可續傳暫存檔，保留 MISMATCH 並記錄版本、路徑與大小，另行判斷，勿直接歸因於斷線。
- 判定實機通過須確認情境已觸發、檔案結果符合、同一桌面連線仍可用且 Probe 成功。若無法確認是否發生拒絕或預期 API 錯誤，請據實註記。每輪保留 JSON、時間、版本及去識別化紀錄。完成後釋放鎖，重新驗證來源。確認不再需要證據後只清理自行建立的測試目錄。

## 查核依據　2026-12-23

- [PR #443](https://github.com/ultravnc/UltraVNC/pull/443) 與 [單一提交差異](https://github.com/eric2100/UltraVNC/commit/d410a66ec725605682a27ae4978960cf9092af80)。Viewer 的兩個 pending 旗標移至處理函式之前清除，失敗的本機 offer 改為迴圈，讀取失敗不再依賴非零長度，EOF 結構零初始化。
- [Viewer 傳輸處理](https://github.com/eric2100/UltraVNC/blob/d410a66ec725605682a27ae4978960cf9092af80/vncviewer/FileTransfer.cpp) 與 [按鈕名稱](https://github.com/ultravnc/UltraVNC/blob/0437b5fc804c6eb93f8c570a3090710e573c07f8/vncviewer/res/vncviewer.rc)。
- [Server 的暫存檔與失敗回覆](https://github.com/ultravnc/UltraVNC/blob/0437b5fc804c6eb93f8c570a3090710e573c07f8/winvnc/winvnc/vncclient.cpp) 與 [rfbPartialFilePrefix 定義](https://github.com/ultravnc/UltraVNC/blob/0437b5fc804c6eb93f8c570a3090710e573c07f8/rfb/rfbproto.h)。若 Server 版本不同，請確認實際暫存名稱。
- [Microsoft FileStream.Lock](https://learn.microsoft.com/en-us/dotnet/api/system.io.filestream.lock) 與 [Windows LockFile](https://learn.microsoft.com/en-us/windows/win32/api/fileapi/nf-fileapi-lockfile)。
- PR 原有 C++ 模擬以特定拒絕序列在修正前漏掉第 14 筆回覆，修正後上、下載各處理 10,000 筆。該測試未使用網路。此處未重跑該模擬，也沒有實機傳輸或封包證據可證明原始 90 MB 中斷的原因。
