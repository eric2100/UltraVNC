# UltraVNC 1.8.4.8-dev-3 非官方・流浪翰自製加強版

本候選版納入官方已合併的 #455 下載穩定性、#457 非 UltraVNC 伺服器畫面尺寸、#456 Unicode／DIBV5 貼上、延遲要求回退及剪貼簿序號修正，保留先前自製版與安全設定功能。尚未正式發布。

連線後，在本機複製文字或截圖，切回檢視器按 Ctrl+V。兩端須允許延伸剪貼簿，文字須啟用 Unicode 同步。圖片請貼到小畫家等支援圖片的程式。檔案仍沿用原本的直接傳送選項。

這是 [UltraVNC](https://github.com/ultravnc/UltraVNC) 的臺灣繁體中文社群 fork，由流浪翰維護。本版合併官方原始碼 commit [bbae4988](https://github.com/ultravnc/UltraVNC/tree/bbae49887a183788f5cf216ca752b5f5d1128f75)（上游開發原始碼標示 1.8.4.8，尚非官方公開發行版），保留既有加強版修正，內含 noVNC c957d1b4。依上游原始碼版本 1.8.4.8 命名，自製修訂號 -dev-3；仍為非官方開發預覽版。

## 內容

- 連線視窗重新排版；「我的最愛」可保存直接連線或中繼器位址，選取後帶入欄位，再按連線。收藏與歷史紀錄分開，以個別 Windows 使用者的登錄檔保存，不包含密碼或安全設定。

- 可將同一資料夾的檔案或子資料夾拖進已連線的檢視器，送到遠端目前作用中的檔案總管資料夾。無法判斷目的地時，會開啟檔案傳輸視窗供你選擇。
- 在「剪貼簿」選單勾選「Ctrl+V 直接傳送檔案」即可在本次連線貼上檔案。按一下右下角的進度視窗可查看詳細資料或取消。

- Viewer 與 Server、連線及憑證警告、伺服器設定、權杖管理員及遠端工作階段選擇的繁中介面。
- 繁中 WebViewer、中繼器管理頁面及命令列工具。
- SecureVNCPlugin 設定視窗由 Server 套用翻譯，建置時沿用官方簽章外掛。
- 單一 x64 Inno Setup 提供一般安裝與遠端更新，介面依 Windows 設定切換淺色與深色。在被控端選擇「遠端更新部署」後，Windows 工作排程器會在背景完成更新。VNC 連線會在服務重啟時暫時中斷，確認服務恢復後安裝視窗會自動關閉，之後可用原設定重新連線。若更新失敗或逾時，視窗會保留提示。更新失敗時會嘗試還原舊檔並重新啟動服務。更新結果記錄在安裝目錄的 `update-backup-*` 資料夾內的 `update.log`。如果還沒建立備份目錄便失敗，請查看 `%ProgramData%\UltraVNC-RemoteUpdate-*` 內的同名記錄。
- 安裝 Viewer 或 Server 後，可從開始功能表「檢查 UltraVNC 更新」或「UltraVNC 自動更新設定」操作。一般權限無參數啟動已安裝的 Viewer 時，會在背景檢查[可用版本](https://github.com/eric2100/UltraVNC/releases)。可攜版、命令列連線與系統管理員啟動不觸發 Viewer 自動檢查。Server 保留通知區選單。
- Server 與 Viewer 共用目前 Windows 使用者的「UltraVNC 自動更新設定」。預設只更新正式版，可選「正式版及 Beta 測試版」納入 GitHub 預發行版與 -dev 版。手動與自動檢查使用相同選項，切回正式版不會降版。兩端共用同一個安裝包，不會各自重複下載。
- 每位使用者預設每日檢查一次。選「否」延到下次每日檢查，網路失敗後最快 30 分鐘可再次觸發。手動檢查不受限。確認下載後會核對 GitHub SHA-256，再由使用者核准安裝。更新服務可能中斷連線。
- 遠端相容性仍在測試，包含曾出現通過密碼驗證後逾時的情況。

## 在 Windows 建置 x64 安裝程式

需要 Git、PowerShell 7、Visual Studio 2022 或 Build Tools 的 C++ 桌面開發工作負載、Windows SDK、vcpkg、Inno Setup 6.7 及 innounp 2.70.1 或較新版本。請下載官方 **1.8.4.6-dev x64 安裝程式**，作為原始簽章外掛、驅動程式及其餘上游資源的輸入。建置腳本會核對官方 SHA-256 `dcb0870a2023e824f158201df04af8d559bed2c76217747e31320b333124f371`。 [官方下載頁](https://uvnc.com/downloads/ultravnc/176-ultravnc-1-8-4-6.html)

```powershell
git clone --branch zh-tw-enhanced https://github.com/eric2100/UltraVNC.git
Set-Location UltraVNC
.\installer\zh-tw\Build.ps1 -OfficialSetup C:\Downloads\UltraVNC_1846-dev_x64_Setup.exe -VcpkgRoot C:\vcpkg
```

將 `innounp.exe` 加入 PATH，或使用 `-InnoUnpacker` 指定完整路徑。Inno Setup 若安裝在其他目錄，以 `-InnoCompiler` 指定 `ISCC.exe`。也可用 `-Dependencies` 指向既有的 vcpkg `x64-windows-static` 目錄。安裝程式預設輸出至 `out/zh-tw/`。建置使用固定的上游 noVNC 子模組。 [安裝與建置原始碼](installer/zh-tw/)

發布加強版時，基礎版本必須與實際採用的官方上游原始碼版本相同，自製版次使用連字號遞增，不自行提升官方版本；若基底尚未正式發行，清楚標為非官方開發預覽版。請讓版本尾碼、安裝程式檔名與更新器的標籤一致。例如標籤為 `v1.8.4.8-dev-3` 時，請上傳單一安裝檔 `UltraVNC-1.8.4.8-dev-3-x64-zh-TW-Enhanced-Setup.exe`。更新器會核對版本、下載網址、檔案大小與 SHA-256。

從 1.8.4.8-1／-2／-3 預覽版改為 1.8.4.8-dev-3 時，舊版更新器可能將新標籤視為較早的版本，請先手動安裝一次。

從舊版點號命名（包括誤標的 1.8.4.7-dev.1、1.8.4.7-dev.2）升級時，舊版檢查器不認得新的連字號版號。請先到 [GitHub Releases](https://github.com/eric2100/UltraVNC/releases) 手動下載新版安裝程式，安裝完成後即可使用新版檢查器。

## 授權

本分支的 UltraVNC 繁中修改與安裝腳本沿用上游 [GNU GPL v3](LICENSE)。原始版權聲明及第三方元件授權仍適用。官方簽章外掛、驅動程式和未修改的上游二進位檔由官方下載取得。 [上游 UltraVNC](https://github.com/ultravnc/UltraVNC)

---


<!--
// This file is part of UltraVNC
// https://github.com/ultravnc/UltraVNC
// https://uvnc.com/
//
// SPDX-License-Identifier: GPL-3.0-or-later
//
// SPDX-FileCopyrightText: Copyright (C) 2002-2026 UltraVNC Team Members. All Rights Reserved.
//
-->


<p align="center">
  <h2 align="center">UltraVNC</h2>
  <p align="center">Remote Access Tools</p>
</p>
<p align="center">
  <a href="https://uvnc.com/">
    <img src="https://uvnc.com/images/Viewer1230.png" alt="UltraVNC Viewer" width="250">
  </a>
  <br><br>
  <a href="https://github.com/orgs/ultravnc/followers" target="_blank" rel="noopener"><img src="https://img.shields.io/github/followers/ultravnc?color=%23066da5&label=followers&logo=github&logoColor=%23fff&style=flat-square" alt="UltraVNC GitHub Followers"></a>
  <a href="https://github.com/ultravnc/UltraVNC/stargazers" target="_blank" rel="noopener"><img src="https://img.shields.io/github/stars/ultravnc/UltraVNC?color=%23066da5&label=stars&logo=github&logoColor=%23fff&style=flat-square" alt="UltraVNC GitHub Stars"></a>
  <a href="https://github.com/ultravnc/UltraVNC/watchers" target="_blank" rel="noopener"><img src="https://img.shields.io/github/watchers/ultravnc/UltraVNC?color=%23066da5&label=watchers&logo=github&logoColor=%23fff&style=flat-square" alt="UltraVNC GitHub Watchers"></a>
  <a href="https://github.com/ultravnc/UltraVNC/network" target="_blank" rel="noopener"><img src="https://img.shields.io/github/forks/ultravnc/UltraVNC?color=%23066da5&label=forks&logo=github&logoColor=%23fff&style=flat-square" alt="UltraVNC GitHub Forks"></a>
  <a href="https://github.com/ultravnc/UltraVNC/graphs/contributors" target="_blank" rel="noopener"><img src="https://img.shields.io/github/contributors/ultravnc/UltraVNC?color=%23066da5&label=contributors&logo=github&logoColor=%23fff&style=flat-square" alt="UltraVNC GitHub Contributors"></a>
  <a href="https://github.com/ultravnc/UltraVNC/tags" target="_blank" rel="noopener"><img src="https://img.shields.io/github/v/tag/ultravnc/UltraVNC?color=%23066da5&label=tag&logo=github&logoColor=%23fff&style=flat-square" alt="UltraVNC GitHub Tags"></a>
  <a href="https://github.com/ultravnc/UltraVNC/blob/main/LICENSE" target="_blank" rel="noopener"><img src="https://img.shields.io/github/license/ultravnc/UltraVNC?color=%23066da5&label=license&logo=github&logoColor=%23fff&style=flat-square" alt="UltraVNC GitHub License"></a>
  <a href="https://github.com/ultravnc/UltraVNC" target="_blank" rel="noopener"><img src="https://img.shields.io/github/last-commit/ultravnc/UltraVNC/main?color=%23066da5&label=last%20commit&logo=github&logoColor=%23fff&style=flat-square" alt="UltraVNC GitHub Last Commit"></a>
</p>

<a href="https://uvnc.com/">UltraVNC</a> is a powerful, easy to use and free - remote pc access softwares - that can display the screen of another computer (via internet or network) on your own screen. The program allows you to use your mouse and keyboard to control the other PC remotely. It means that you can work on a remote computer, as if you were sitting in front of it, right from your current location.

VNC, the Remote Frame Buffer protocol (RFB) allows a desktop to be viewed and controlled remotely over the Internet. A VNC Server must be run on the computer sharing the desktop, a VNC client must be run on the computer that will access the shared desktop.

---

### Supported operating systems
- 🔗 Windows 7, 8, 8.1, 10, 11, Server 2008 R2, Server 2012, Server 2012 R2, Server 2016, Server 2019, Server 2022, Server 2025: current version: https://uvnc.com/downloads/ultravnc.html
- 🔗 Windows XP, Windows Server 2003, Vista, Server 2003 R2, Server 2008: latest version: https://uvnc.com/downloads/ultravnc/129-download-ultravnc-1231.html
- 🔗 Windows 2000: latest version: https://uvnc.eu/download/1215/Ultravnc_w2k_1215.zip
- 🔗 Windows 95**, 98**, Me**, NT4**: latest version: https://uvnc.eu/download/102/

Its embedded JavaViewer allows you to connect (and make File transfers) from a simple Web Browser on any system supporting Java (Linux, Mac OS, ...) to an UltraVNC Server.
PcHelpWare and uvnc2me require XP or later.

<p align="center">
  <a href="https://en.wikipedia.org/wiki/C_(programming_language)" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/C-00599C?style=for-the-badge&logo=c&logoColor=white" alt="C"></a>
  <a href="https://en.wikipedia.org/wiki/C%2B%2B" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/C%2B%2B-00599C?style=for-the-badge&logo=c%2B%2B&logoColor=white" alt="C++"></a>
  <a href="https://www.java.com/" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/java-%23ED8B00.svg?style=for-the-badge&logo=openjdk&logoColor=white" alt="Java"></a>
</p>

<p align="center">UltraVNC Viewer works with all VNC Servers<br><br>
  <a href="https://www.microsoft.com/windows/" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/Windows-0078D6?style=for-the-badge&logo=windows&logoColor=white" alt="Microsoft Windows"></a>
  <a href="https://www.linux.org/" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/Linux-FCC624?style=for-the-badge&logo=linux&logoColor=black" alt="Linux"></a>
  <a href="https://www.apple.com/macos/" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/mac%20os-000000?style=for-the-badge&logo=macos&logoColor=F0F0F0" alt="Apple MacOS"></a>
</p>

<p align="center">UltraVNC Server works on Microsoft Windows OS<br><br>
  <a href="https://www.microsoft.com/windows/" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/Windows-0078D6?style=for-the-badge&logo=windows&logoColor=white" alt="Microsoft Windows"></a>
</p>

---

### Compatibility
All VNC flavors follow the RFB protocol. This common start point means that most of the VNC flavours available today "usually" talk nicely together, allowing for easy cross platform desktop sharing to occur.
PcHelpWare and uvnc2me are not RFB compatible.

#### Viewer file paste

Drop files or folders from one local Explorer directory onto the connected Viewer to copy them. A drop is a one-time send gesture. It does not enable Ctrl+V or replace the clipboard. The destination is the foreground Explorer folder on the remote PC, regardless of the pointer position. If the Viewer cannot identify the folder, select it in File Transfer. Windows may block drops from a non-elevated Explorer to an elevated Viewer.

Copy files or folders in one local Explorer directory and use the Viewer's Clipboard menu to paste them. Direct Ctrl+V requires explicit opt-in for each connection. The remote folder is detected only when the peer negotiates the UltraVNC file-transfer capability. Service mode requires file-transfer user impersonation and a logged-in user's token; with impersonation disabled you must choose the remote folder manually. If Explorer is unavailable, hangs, has multiple tabs sharing the foreground window (Windows 11), or the target is outside the configured file-transfer root, choose the destination manually. Normal file-transfer permissions and overwrite prompts still apply.

With direct Ctrl+V enabled, a small progress window appears in the lower-right corner of the Viewer's monitor. Click it to open File Transfer for details or cancellation. If a destination cannot be resolved or the transfer needs attention, the full dialog is shown. The Clipboard menu still opens File Transfer for manual review.

---

### Remote PC Access Software
If you provide computer support, you can quickly access your customer's computers from anywhere in the world and resolve helpdesk issues remotely! With addons like Single Click (SC) your customers don't even have to pre-install software or execute complex procedures to get remote helpdesk support.

---

### Who Should Use UltraVNC
Anyone who needs to support local or remote Windows users will find UltraVNC Products are must-have tools UltraVNC Products have been specifically designed to answer the needs of:
- 📌 Help Desk (Internal/External)
- 📌 IT departments
- 📌 Remote Computer Support companies
- 📌 Remote Computer Access
- 📌 Remote demonstration
- 📌 eLearning, classroom control
- 📌 Individuals that want to help their relatives and friends, or access their home PC from work or cybercafes

---

### About Us
We are a small team of highly motivated and cool people :-)
Our goal is to make the more powerful, user-friendly and no-brainer free Remote Control software available.

<a href="https://uvnc.com/">UltraVNC</a> is Free and distributed under the terms of the <a href="https://github.com/ultravnc/UltraVNC/blob/main/LICENSE">GNU General Public License</a>.

The UltraVNC project is born in 2002, the first UltraVNC version has been released 2002-12-05, following the merger of two projects:
- Vdacc-VNC started by Rudi De Vos in 1999
- eSVNC started by Sam in 2002

The UltraVNC team is made up of two people:
- Rudi De Vos
- Ludovic Bocquet

Contact:
- 📫 uvnc@skynet.be
- 💬 For technical questions, use the <a href="https://forum.uvnc.com/">FORUM</a> or <a href="https://github.com/ultravnc/UltraVNC/issues">GitHub</a> first.

---

### Our links
- 🚩 [Website](https://uvnc.com/)
- 🚩 [Forum](https://forum.uvnc.com/)
- 🚩 [GitHub](https://github.com/ultravnc)
- 🚩 [GitHub Issues](https://github.com/ultravnc/UltraVNC/issues)
- 🚩 [GitHub Pull requests](https://github.com/ultravnc/UltraVNC/pulls)
- 🚩 [Mastodon/Fediverse](https://mastodon.social/@ultravnc)
- 🚩 [Bluesky/AT Protocol](https://bsky.app/profile/ultravnc.bsky.social)
- 🚩 [Facebook](https://www.facebook.com/ultravnc1)
- 🚩 [X/Twitter](https://x.com/ultravnc1)
- 🚩 [Reddit](https://www.reddit.com/r/ultravnc)
- 🚩 [OpenHub](https://openhub.net/p/ultravnc)

---

### Compile and build in Visual Studio
- 🛠️ Visual Studio: 2017 | 2019 | 2022 | 2026
- 🛠️ Netwide Assembler (NASM): https://nasm.us/
- ⚙️ vncviewer.sln to build UltraVNC Viewer
- ⚙️ winvnc.sln to build UltraVNC Server

---

<div align="center">
  Copyright ©️ 2002-2026 <a href="https://uvnc.com/">UltraVNC</a> Team Members. All Rights Reserved.
</div>

---

<p align="center">
  <a href="https://github.com/ultravnc" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/github-%23121011.svg?style=for-the-badge&logo=github&logoColor=white" alt="UltraVNC GitHub"></a>
  <a href="https://mastodon.social/@ultravnc" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/mastodon-black?style=for-the-badge&logo=mastodon" alt="UltraVNC Mastodon"></a>
  <a href="https://bsky.app/profile/ultravnc.bsky.social" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/Bluesky-0285FF?style=for-the-badge&logo=Bluesky&logoColor=white" alt="UltraVNC Bluesky"></a>
  <a href="https://www.facebook.com/Ultravnc1" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/Facebook-%231877F2.svg?style=for-the-badge&logo=Facebook&logoColor=white" alt="UltraVNC Facebook"></a>
  <a href="https://x.com/ultravnc1" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/X-%23000000.svg?style=for-the-badge&logo=X&logoColor=white" alt="UltraVNC X/Twitter"></a>
  <a href="https://www.reddit.com/r/ultravnc" target="_blank" rel="noopener"><img src="https://img.shields.io/badge/Reddit-000?style=for-the-badge&logo=reddit&logoColor=FF4500" alt="UltraVNC Reddit"></a>
</p>
