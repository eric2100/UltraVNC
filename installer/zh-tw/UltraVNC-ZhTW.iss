#define MyAppName          "UltraVNC"
#define MyAppID            "Ultravnc2"
#define MyAppPublisher     "uvnc"
#define MyAppCopyright     "Copyright © 2002-2026 UltraVNC Team Members. All Rights Reserved."
#define MyAppPublisherURL  "https://uvnc.com/"
#define MyAppSupportURL    "https://forum.uvnc.com/"
#define MyAppUpdatesURL    "https://uvnc.com/"
#define Major
#define Minor
#define Rev
#define Build
#define MyAppVersion GetVersionComponents('64\xp\winvnc.exe', Major, Minor, Rev, Build)
#define MyAppOutputVersion Str(Major) + Str(Minor) + Str(Rev) + Str(Build)


[Setup]
AppName=UltraVNC 1.8.4.6-dev 非官方・流浪翰繁中加強版
AppVersion={#MyAppVersion}
VersionInfoVersion={#MyAppVersion}
AppVerName=UltraVNC 1.8.4.6-dev 非官方・流浪翰繁中加強版


AppPublisher=流浪翰
AppCopyright={#MyAppCopyright}
AppPublisherURL=https://github.com/eric2100/UltraVNC/tree/zh-tw-enhanced
AppSupportURL={#MyAppSupportURL}
AppUpdatesURL={#MyAppUpdatesURL}


DefaultDirName={pf}\{#MyAppPublisher}\{#MyAppName}
DefaultGroupName={#MyAppName}

WindowVisible=false
DisableStartupPrompt=true
DisableReadyPage=false
ChangesAssociations=true
PrivilegesRequired=admin
AppID={#MyAppID}
UninstallRestartComputer=false
DirExistsWarning=no
OutputDir=setupfile
OutputBaseFilename=UltraVNC-1.8.4.6-dev-x64-zh-TW-Enhanced-Setup
SetupLogging=yes
UserInfoPage=false
ShowLanguageDialog=yes
LanguageDetectionMethod=none
UsePreviousLanguage=no
AllowUNCPath=false
WindowShowCaption=false
WindowStartMaximized=false
WindowResizable=false
Compression=lzma/Ultra
AlwaysRestart=false
CloseApplications=yes
VersionInfoDescription=UltraVNC 1.8.4.6-dev 非官方・流浪翰繁中加強版
WizardImageBackColor=clWhite
WizardImageStretch=false
SetupIconFile=icon\UltraVNC.ico
WizardImageFile=bmp\UltraVNC-splash.bmp
WizardSmallImageFile=bmp\UltraVNC-logo.bmp
InfoAfterFile=text\Info.txt
InfoBeforeFile=text\Changes.txt
LicenseFile=text\Licence.txt
InternalCompressLevel=Ultra
SolidCompression=true
VersionInfoCompany=流浪翰
VersionInfoCopyright={#MyAppCopyright}
VersionInfoProductName={#MyAppName}
VersionInfoProductVersion={#MyAppVersion}
UninstallDisplayName=UltraVNC 非官方・流浪翰繁中加強版
ArchitecturesInstallIn64BitMode=x64
ArchitecturesAllowed=x64
UninstallIconFile={app}\winvnc.exe

[Languages]
Name: zhtw; MessagesFile: "ChineseTraditional.isl"; InfoBeforeFile: "text\Changes-zh-TW.txt"; InfoAfterFile: "text\Info-zh-TW.txt"
Name: en; MessagesFile: compiler:Default.isl
Name: de; MessagesFile: compiler:Languages\german.isl
Name: fr; MessagesFile: compiler:Languages\french.isl
Name: it; MessagesFile: compiler:Languages\italian.isl

[CustomMessages]
zhtw.RepeaterName=UltraVNC 中繼器
en.RepeaterName=UltraVNC Repeater
zhtw.ServerName=UltraVNC 伺服器
en.ServerName=UltraVNC Server
zhtw.ViewerName=UltraVNC 檢視器
en.ViewerName=UltraVNC Viewer
zhtw.LauncherName=UltraVNC 啟動程式
en.LauncherName=UltraVNC Launcher
zhtw.SettingsShortcut=UltraVNC 伺服器設定
en.SettingsShortcut=UltraVNC Server - Settings
zhtw.ListenShortcut=UltraVNC 檢視器（監聽模式）
en.ListenShortcut=UltraVNC Viewer (Listen Mode)
zhtw.ListenEncryptShortcut=UltraVNC 檢視器（加密監聽模式）
en.ListenEncryptShortcut=UltraVNC Viewer (Listen Mode Encrypt)
zhtw.RemoteDeployTitle=遠端更新部署
en.RemoteDeployTitle=Remote update deployment
zhtw.RemoteDeploySubtitle=選擇安裝方式
en.RemoteDeploySubtitle=Choose how to install
zhtw.RemoteDeployHelp=勾選後會更新被控端既有的 UltraVNC 服務，沿用目前設定。未勾選時繼續一般安裝。
en.RemoteDeployHelp=Select this option to update the installed UltraVNC service and retain its settings. Leave it unchecked to continue with normal setup.
zhtw.RemoteDeployConfirm=更新會暫時中斷 VNC 連線。被控端會繼續更新並重新啟動服務。確定開始更新？
en.RemoteDeployConfirm=The VNC connection will briefly drop. Setup will continue on this computer and restart the service. Start the update?
zhtw.RemoteDeployPreflightFailed=更新前檢查失敗。請確認已安裝 UltraVNC 1.8.4.6 或更早版本，且 uvnc_service 已啟用。
en.RemoteDeployPreflightFailed=Preflight failed. Verify that UltraVNC 1.8.4.6 or earlier is installed and uvnc_service is enabled.
zhtw.RemoteDeployFailed=遠端更新失敗。請查看 UltraVNC 安裝目錄中 update-backup 資料夾的 update.log。
en.RemoteDeployFailed=Remote update failed. Check update.log in the update-backup folder under the UltraVNC installation directory.
zhtw.StopExistingFailed=無法停止 UltraVNC 服務。請確認服務狀態後，再執行安裝。
en.StopExistingFailed=The UltraVNC service could not be stopped. Check its status and run Setup again.
zhtw.firewall=正在設定 Windows 防火牆…
zhtw.LaunchProgram=安裝完成後啟動 UltraVNC
zhtw.FullInstall=完整安裝
zhtw.CustomInstall=自訂安裝
zhtw.RepeaterInstall=只安裝中繼器
zhtw.UpgradeInstall=升級
zhtw.ServerOnly=只安裝 UltraVNC 伺服器
zhtw.ServerOnlyS=只安裝 UltraVNC 伺服器（無聲模式）
zhtw.ViewerOnly=只安裝 UltraVNC 檢視器
zhtw.InstallService=將 %1 註冊為系統服務
zhtw.ServerConfig=伺服器設定：
zhtw.StartService=啟動或重新啟動 %1 服務
zhtw.CreateDesktopIcons=建立 %1 桌面捷徑
zhtw.Starting=正在啟動 %1 服務…
zhtw.Stopping=正在停止 %1 服務…
zhtw.Removing=正在移除 %1 服務…
zhtw.Registering=正在註冊 %1 服務…
zhtw.Passwd=正在檢查初始密碼…
zhtw.IsDonateAndMailDonateHint=支持 UltraVNC
zhtw.AddingTrustedPublisher=正在加入受信任的發行者…
zhtw.InstallingVirtualDriver=正在安裝虛擬顯示器驅動程式…
zhtw.UninstallingVirtualDriver=正在解除安裝虛擬顯示器驅動程式…
zhtw.RemovingTrustedPublisher=正在移除受信任的發行者…
zhtw.AddVirtualMonitorDriverWin10=安裝虛擬顯示器驅動程式（Windows 10／11）
zhtw.ShowLatestVersions=查看最新版本
zhtw.AssocFileExtension=將 %2 檔案與 %1 建立關聯

en.firewall=Configuring Windows firewall...
en.LaunchProgram=Start UltraVNC after finishing installation
en.FullInstall=Full installation
en.CustomInstall=Custom installation
en.RepeaterInstall=Repeater
en.UpgradeInstall=Upgrade
en.ServerOnly=UltraVNC Server Only
en.ServerOnlyS=UltraVNC Server Only "silent"
en.ViewerOnly=UltraVNC Viewer Only
en.InstallService=&Register %1 as a system service
en.ServerConfig=Server configuration:
en.StartService=&Start or restart %1 service
en.CreateDesktopIcons=Create %1 &desktop icons
en.Starting=Starting %1 service...
en.Stopping=Stopping %1 service...
en.Removing=Removing %1 service...
en.Registering=Registering %1 service...
en.Passwd=Check set initial password...
en.IsDonateAndMailDonateHint=Support UltraVNC - Thank you!
en.AddingTrustedPublisher=Adding trusted publisher...
en.InstallingVirtualDriver=Installing virtual driver...
en.UninstallingVirtualDriver=Uninstalling virtual driver...
en.RemovingTrustedPublisher=Removing trusted publisher...
en.AddVirtualMonitorDriverWin10=Add virtual monitor driver (Windows 10/11)
en.ShowLatestVersions=Show latest versions

de.firewall=Die Windows Firewall wird konfiguriert...
;de.LaunchProgram=
de.FullInstall=Vollständige Installation
de.CustomInstall=Benutzerdefinierte Installation
;de.RepeaterInstall=
;de.UpgradeInstall=
de.ServerOnly=Nur UltraVNC Server
de.ServerOnlyS=Nur UltraVNC Server "silent"
de.ViewerOnly=Nur UltraVNC Viewer
de.InstallService=%1 als System-Dienst &registrieren
de.ServerConfig=Server Konfiguration:
de.StartService=%1 Dienst (erneut) &starten
de.CreateDesktopIcons=%1 &Desktop-Symbole anlegen
de.Starting=%1 Dienst starten...
de.Stopping=%1 Dienst stoppen...
de.Removing=%1 Dienst entfernen...
de.Registering=%1 Dienst registrieren...
de.Passwd=Check set initial password...
;de.IsDonateAndMailDonateHint=
;de.AddingTrustedPublisher=
;de.InstallingVirtualDriver=
;de.UninstallingVirtualDriver=
;de.RemovingTrustedPublisher=
;de.AddVirtualMonitorDriverWin10=
;de.ShowLatestVersions=

fr.firewall=Configuration du Pare Feu de Windows...
;fr.LaunchProgram=
fr.FullInstall=Installation complète
fr.CustomInstall=Installation personnalisée
;fr.RepeaterInstall=
;fr.UpgradeInstall=
fr.ServerOnly=Seulement UltraVNC Server
fr.ServerOnlyS=Seulement UltraVNC Server "mode silencieux"
fr.ViewerOnly=Seulement UltraVNC Viewer
fr.InstallService=&Installation et enregistrement d'%1 comme service système
fr.ServerConfig=Configuration serveur:
fr.StartService=&Démarrer ou redémarrer %1 le service
fr.CreateDesktopIcons=Créer les icônes d'%1 sur le &bureau
fr.Starting=Démarrage du service %1...
fr.Stopping=Arrêt du service %1...
fr.Removing=Suppression du service %1...
fr.Registering=Enregistrement du service %1...
fr.Passwd=Vérification du mot de passe initial...
;fr.IsDonateAndMailDonateHint=
;fr.AddingTrustedPublisher=
;fr.InstallingVirtualDriver=
;fr.UninstallingVirtualDriver=
;fr.RemovingTrustedPublisher=
;fr.AddVirtualMonitorDriverWin10=
;fr.ShowLatestVersions=

it.firewall=Configurazione firewall di Windows...
it.LaunchProgram=Avvia UltraVNC dopo aver cmpletato l'installazione
it.FullInstall=Installazione completa
it.CustomInstall=Installazione personalizzata
it.RepeaterInstall=Repeater
it.UpgradeInstall=Aggiorna
it.ServerOnly=Solo UltraVNC Server
it.ServerOnlyS=Solo UltraVNC Server "modalità silenziosa"
it.ViewerOnly=Solo UltraVNC Viewer
it.InstallService=&Registra '%1' come servizio di sistema
it.ServerConfig=Configurazione server:
it.StartService=&Avvia o riavvia servizio '%1'
it.CreateDesktopIcons=Crea icona &desktop %1
it.Starting=Avvio servizio '%1'...
it.Stopping=Stop servizio '%1'...
it.Removing=Rimozione servizio '%1'...
it.Registering=Registrazione servizio '%1'...
it.Passwd=Controllo password iniziale impostata...
it.IsDonateAndMailDonateHint=Supporta UltraVNC - Grazie!
it.AddingTrustedPublisher=Aggiunta di un editore attendibile...
it.InstallingVirtualDriver=Installazione driver virtuale...
it.UninstallingVirtualDriver=Disinstallazione driver virtuale...
it.RemovingTrustedPublisher=Rimozione editore attendibile...
it.AddVirtualMonitorDriverWin10=Aggiungi driver monitor virtuale (Win 10)
it.ShowLatestVersions=Visualizza ultime versioni

[Types]
Name: full; Description: {cm:FullInstall}
Name: server; Description: {cm:ServerOnly}
Name: server_silent; Description: {cm:ServerOnlyS}
Name: viewer; Description: {cm:ViewerOnly}
Name: repeater; Description: {cm:RepeaterInstall}
Name: custom; Description: {cm:CustomInstall}; Flags: iscustom
Name: Upgrade; Description: {cm:UpgradeInstall}

[Components]
Name: "UltraVNC_Repeater"; Description: "{cm:RepeaterName}"; Types: full repeater; Flags: disablenouninstallwarning
Name: "UltraVNC_Server"; Description: "{cm:ServerName}"; Types: full server; Flags: disablenouninstallwarning
Name: "UltraVNC_Viewer"; Description: "{cm:ViewerName}"; Types: full viewer; Flags: disablenouninstallwarning

[Tasks]
Name: "installservice"; Description: "{cm:InstallService,UltraVNC Server}"; GroupDescription: "{cm:ServerConfig}"; Components: UltraVNC_Server; MinVersion: 0,1; Check: isTaskChecked('installservice')
Name: "installservice"; Description: "{cm:InstallService,UltraVNC Server}"; GroupDescription: "{cm:ServerConfig}"; Components: UltraVNC_Server; MinVersion: 0,1; Flags: unchecked; Check: not(isTaskChecked('installservice'))
Name: "startservice"; Description: "{cm:StartService,UltraVNC}"; GroupDescription: "{cm:ServerConfig}"; Components: UltraVNC_Server ; MinVersion: 0,1; Check: isTaskChecked('startservice')
Name: "startservice"; Description: "{cm:StartService,UltraVNC}"; GroupDescription: "{cm:ServerConfig}"; Components: UltraVNC_Server ; MinVersion: 0,1; Flags: unchecked; Check: not(isTaskChecked('startservice'))
Name: "desktopicon"; Description: "{cm:CreateDesktopIcons,UltraVNC}"; Components: UltraVNC_Viewer UltraVNC_Server ; Check: isTaskChecked('desktopicon')
Name: "desktopicon"; Description: "{cm:CreateDesktopIcons,UltraVNC}"; Components: UltraVNC_Viewer UltraVNC_Server ; Flags: unchecked; Check: not(isTaskChecked('desktopicon'))
Name: "associate"; Description: "{cm:AssocFileExtension,UltraVNC Viewer,.vnc}"; Components: UltraVNC_Viewer; Check: isTaskChecked('associate')
Name: "associate"; Description: "{cm:AssocFileExtension,UltraVNC Viewer,.vnc}"; Components: UltraVNC_Viewer; Flags: unchecked; Check: not(isTaskChecked('associate'))
Name: "installDriver"; Description: "{cm:AddVirtualMonitorDriverWin10}";Components: UltraVNC_Server;  MinVersion: 10.0.1607; Flags: unchecked

[Files]
Source: "Remote-Update.ps1"; Flags: dontcopy
Source: "payload.json"; DestDir: "{tmp}\remote-assets"; Flags: dontcopy
Source: "payload\*"; DestDir: "{tmp}\remote-assets\payload"; Flags: dontcopy recursesubdirs
Source: "bmp\isdonate.bmp"; Flags: dontcopy
; component independent files
Source: "download\isxdl.dll"; Flags: dontcopy
; Add the ISSkin DLL used for skinning Inno Setup installations.
; Add the Visual Style resource contains resources used for skinning,
; you can also use Microsoft Visual Styles (*.msstyles) resources.
Source: "icon\UltraVNC.ico"; Flags: dontcopy
Source: "bmp\WizModernSmallImage-IS.bmp"; Flags: dontcopy


Source: "text\Changes.txt"; DestDir: "{app}"
Source: "text\Licence.txt"; DestDir: "{app}"
Source: "text\Info.txt"; DestDir: "{app}"

Source: "ultravnc.cer"; DestDir: "{app}"; Flags: deleteafterinstall

; server files
; winvnc.exe needs to be first here because it triggers stopping UltraVNC Server service/app.
Source: "64\xp\winvnc.exe"; DestDir: "{app}"; DestName: "winvnc.exe"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server

Source: "64\xp\TokenSetup.exe"; DestDir: "{app}"; DestName: "TokenSetup.exe"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\TokenValidator.dll"; DestDir: "{app}"; DestName: "TokenValidator.dll"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server

Source: "64\xp\vnchooks.dll"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\ddengine64.dll"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\UVncVirtualDisplay64\*"; DestDir: "{app}\UVncVirtualDisplay64"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\repeater.exe"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Repeater
Source: "64\xp\SecureVNCPlugin64.dsm"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Viewer UltraVNC_Server
Source: "64\xp\uvnckeyboardhelper.exe"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
; MS-Logon I files
Source: "64\xp\logging.dll"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\authadmin.dll"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\workgrpdomnt4.dll"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\ldapauth.dll"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\ldapauthnt4.dll"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\logmessages.dll"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\ldapauth9x.dll"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
; MS-Logon II files
Source: "64\xp\authSSP.dll"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\MSLogonACL.exe"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
; viewer files
Source: "64\xp\vncviewer.exe"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Viewer
Source: "64\UVNC_Launch.exe"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Viewer
Source: "64\xp\setcad.exe"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\setpasswd.exe"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\createpassword.exe"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
;Source: "64\xp\uvnc_settings.exe"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\testauth.exe"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Server
;Source: "preconfig\ultravnc.ini"; DestDir: "{app}"; Flags: onlyifdoesntexist; MinVersion: 0,5.01; Components: UltraVNC_Server
Source: "64\xp\languages\*.dll"; DestDir: "{app}\languages\"; Flags: ignoreversion restartreplace; MinVersion: 0,5.01; Components: UltraVNC_Viewer UltraVNC_Server


; Vista doesn't have a sas.dll
Source: "64\xp\sas.dll"; DestDir: "{app}"; Flags: ignoreversion restartreplace; MinVersion: 0,6.0; OnlyBelowVersion: 0,6.1; Components: UltraVNC_Server

[InstallDelete]
; Remove old uvnc_settings.exe from xp subdirectory (moved to root in new installer)
Type: files; Name: "{app}\uvnc_settings.exe"

[Icons]
Name: "{userdesktop}\{cm:RepeaterName}"; Filename: "{app}\repeater.exe"; IconIndex: 0; Components: UltraVNC_Repeater; Tasks: desktopicon
Name: "{userdesktop}\{cm:ServerName}"; Filename: "{app}\winvnc.exe"; IconIndex: 0; Components: UltraVNC_Server ; Tasks: desktopicon
Name: "{userdesktop}\{cm:ViewerName}"; Filename: "{app}\vncviewer.exe"; IconIndex: 0; Components: UltraVNC_Viewer; Tasks: desktopicon
Name: "{userdesktop}\{cm:LauncherName}"; Filename: "{app}\UVNC_Launch.exe"; MinVersion: 0,6.0; Components: UltraVNC_Viewer; Tasks: desktopicon

Name: "{group}\{cm:RepeaterName}"; Filename: "{app}\repeater.exe"; WorkingDir: "{app}"; IconIndex: 0; Components: UltraVNC_Repeater
Name: "{group}\{cm:ServerName}"; Filename: "{app}\WinVNC.exe"; WorkingDir: "{app}"; IconIndex: 0; Components: UltraVNC_Server
Name: "{group}\{cm:ViewerName}"; Filename: "{app}\vncviewer.exe"; WorkingDir: "{app}"; IconIndex: 0; Components: UltraVNC_Viewer
Name: "{group}\{cm:LauncherName}"; Filename: "{app}\UVNC_Launch.exe"; WorkingDir: "{app}"; MinVersion: 0,6.0; Components: UltraVNC_Viewer

Name: "{group}\{cm:SettingsShortcut}"; Filename: "{app}\WinVNC.exe"; WorkingDir: "{app}"; Parameters: "-settings"; IconIndex: 0; AfterInstall: SetElevationBit('{group}\{cm:SettingsShortcut}.lnk'); Components: UltraVNC_Server
Name: "{group}\UltraVNC Viewer\{cm:ListenShortcut}"; Filename: "{app}\vncviewer.exe"; WorkingDir: "{app}"; Parameters: "-listen"; Components: UltraVNC_Viewer
Name: "{group}\UltraVNC Viewer\{cm:ListenEncryptShortcut}"; Filename: "{app}\vncviewer.exe"; WorkingDir: "{app}"; Parameters: "-dsmplugin SecureVNCPlugin64.dsm -listen 5500"; Components: UltraVNC_Viewer

[Registry]
Root: HKCR; Subkey: .vnc; ValueType: string; ValueName: ; ValueData: VncViewer.Config; Flags: uninsdeletevalue; Tasks: associate
Root: HKCR; Subkey: VncViewer.Config; ValueType: string; ValueName: ; ValueData: VNCviewer Config File; Flags: uninsdeletekey; Tasks: associate
Root: HKCR; Subkey: VncViewer.Config\DefaultIcon; ValueType: string; ValueName: ; ValueData: {app}\vncviewer.exe,0; Tasks: associate
Root: HKCR; Subkey: VncViewer.Config\shell\open\command; ValueType: string; ValueName: ; ValueData: """{app}\vncviewer.exe"" -config ""%1"""; Tasks: associate
//WIN 11
Root: HKCU; Subkey: Software\Classes\.vnc; ValueType: string; ValueName: ; ValueData: VncViewer.Config; Flags: uninsdeletevalue; Tasks: associate
Root: HKCU; Subkey: Software\Classes\VncViewer.Config; ValueType: string; ValueName: ; ValueData: VNCviewer Config File; Flags: uninsdeletekey; Tasks: associate
Root: HKCU; Subkey: Software\Classes\VncViewer.Config\DefaultIcon; ValueType: string; ValueName: ; ValueData: {app}\vncviewer.exe,0; Tasks: associate
Root: HKCU; Subkey: Software\Classes\VncViewer.Config\shell\open\command; ValueType: string; ValueName: ; ValueData: """{app}\vncviewer.exe"" -config ""%1"""; Tasks: associate

[Run]
Filename: "certutil.exe"; Parameters: "-addstore ""TrustedPublisher"" ""{app}\ultravnc.cer"""; Flags: runhidden; StatusMsg: "{cm:AddingTrustedPublisher}"; Components: UltraVNC_Server ; Tasks: installDriver
Filename: "{app}\winvnc.exe"; Parameters: "-installdriver"; Flags: runhidden; StatusMsg: "{cm:InstallingVirtualDriver}"; Components: UltraVNC_Server ; Tasks: installDriver
Filename: "certutil.exe"; Parameters: "-delstore trustedpublisher 01302f6c9f56b5a7b00d148510a5a59e"; Flags: runhidden; StatusMsg: "{cm:RemovingTrustedPublisher}"; Components: UltraVNC_Server ; Tasks: installDriver

Filename: "{app}\setpasswd.exe"; Parameters: "{param:setpasswd|}"; Flags: runhidden; Components: UltraVNC_Server
Filename: "{app}\setpasswd.exe"; Parameters: "-random"; Flags: runhidden; Components: UltraVNC_Server
Filename: "{app}\setcad.exe"; Flags: runhidden; Components: UltraVNC_Server
Filename: "{app}\winvnc.exe"; Flags: nowait postinstall skipifsilent; Description: "{cm:LaunchProgram,{#MyAppName}}"; Components: UltraVNC_Server ; Tasks: not installservice
Filename: "{app}\WinVNC.exe"; Parameters: "-install"; Flags: runhidden; StatusMsg: "{cm:Registering, UltraVNC}"; Components: UltraVNC_Server ; Tasks: installservice
Filename: "net"; Parameters: "start uvnc_service"; Flags: runhidden; StatusMsg: "{cm:Starting,UltraVNC}"; Components: UltraVNC_Server ; Tasks: startservice
Filename: "{syswow64}\netsh"; Parameters: "advfirewall firewall add rule name=""UltraVNC Server TCP"" dir=in action=allow program=""{app}\winvnc.exe"" protocol=TCP enable=yes"; Flags: runhidden; StatusMsg: "{cm:firewall}"; MinVersion: 0,5.01; Components: UltraVNC_Server
Filename: "{syswow64}\netsh"; Parameters: "advfirewall firewall add rule name=""UltraVNC Server UDP"" dir=in action=allow program=""{app}\winvnc.exe"" protocol=UDP enable=yes"; Flags: runhidden; StatusMsg: "{cm:firewall}"; MinVersion: 0,5.01; Components: UltraVNC_Server
Filename: "{syswow64}\netsh"; Parameters: "advfirewall firewall add rule name=""UltraVNC Viewer TCP"" dir=out action=allow program=""{app}\vncviewer.exe"" protocol=TCP enable=yes"; Flags: runhidden; StatusMsg: "{cm:firewall}"; MinVersion: 0,5.01; Components: UltraVNC_Viewer
Filename: "{syswow64}\netsh"; Parameters: "advfirewall firewall add rule name=""UltraVNC Viewer UDP"" dir=out action=allow program=""{app}\vncviewer.exe"" protocol=UDP enable=yes"; Flags: runhidden; StatusMsg: "{cm:firewall}"; MinVersion: 0,5.01; Components: UltraVNC_Viewer
Filename: "https://uvnc.com/downloads/ultravnc.html"; Flags: nowait postinstall shellexec runasoriginaluser skipifsilent; Description: "{cm:ShowLatestVersions}"

[UninstallRun]
Filename: "pnputil.exe"; Parameters: "/delete-driver ""{app}\UVncVirtualDisplay64\UVncVirtualDisplay.inf"" /uninstall"; WorkingDir: "{app}\UVncVirtualDisplay64"; Flags: 64bit runhidden; StatusMsg: "{cm:UninstallingVirtualDriver}"
Filename: "certutil.exe"; Parameters: "-delstore trustedpublisher 01302f6c9f56b5a7b00d148510a5a59e"; Flags: runhidden; StatusMsg: "{cm:RemovingTrustedPublisher}"
Filename: "net"; Parameters: "stop uvnc_service"; Flags: runhidden; StatusMsg: "{cm:Stopping, UltraVNC}"; RunOnceId: "StopVncService"; Components: UltraVNC_Server
Filename: "{app}\WinVNC.exe"; Parameters: "-uninstall"; Flags: runhidden; StatusMsg: "{cm:Removing,UltraVNC}"; RunOnceId: "RemoveVncService"; Components: UltraVNC_Server
Filename: "{syswow64}\netsh"; Parameters: "advfirewall firewall delete rule name=""UltraVNC Server TCP"""; Flags: runhidden; StatusMsg: "{cm:firewall}"; MinVersion: 0,5.01; Components: UltraVNC_Server
Filename: "{syswow64}\netsh"; Parameters: "advfirewall firewall delete rule name=""UltraVNC Server UDP"""; Flags: runhidden; StatusMsg: "{cm:firewall}"; MinVersion: 0,5.01; Components: UltraVNC_Server
Filename: "{syswow64}\netsh"; Parameters: "advfirewall firewall delete rule name=""UltraVNC Viewer TCP"""; Flags: runhidden; StatusMsg: "{cm:firewall}"; MinVersion: 0,5.01; Components: UltraVNC_Viewer
Filename: "{syswow64}\netsh"; Parameters: "advfirewall firewall delete rule name=""UltraVNC Viewer UDP"""; Flags: runhidden; StatusMsg: "{cm:firewall}"; MinVersion: 0,5.01; Components: UltraVNC_Viewer

[_ISTool]
UseAbsolutePaths=true

[ThirdParty]
CompileLogMethod=append


[INI]
Filename: "{commonappdata}\UltraVNC\ultravnc.ini"; Section: "admin"; Key: "Language"; String: "zhtw"; Components: UltraVNC_Server
Filename: "{app}\options.vnc"; Section: "options"; Key: "Language"; String: "zhtw"; Components: UltraVNC_Viewer; Check: ExistingViewerOptions
Filename: "{userappdata}\UltraVNC\options.vnc"; Section: "options"; Key: "Language"; String: "zhtw"; Components: UltraVNC_Viewer; Check: not ExistingViewerOptions

[Code]

var
  RemoteDeployPage: TInputOptionWizardPage;
  RemoteDeployFinished: Boolean;

procedure InitializeWizard();
begin
  RemoteDeployPage := CreateInputOptionPage(wpWelcome,
    CustomMessage('RemoteDeployTitle'), CustomMessage('RemoteDeploySubtitle'),
    CustomMessage('RemoteDeployHelp'), False, False);
  RemoteDeployPage.Add(CustomMessage('RemoteDeployTitle'));
  RemoteDeployPage.Values[0] := False;
end;

function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := WizardSilent and (PageID = RemoteDeployPage.ID);
end;

function RunRemoteDeploy(CheckOnly: Boolean; var ExitCode: Integer): Boolean;
var
  Arguments: String;
  PowerShell: String;
begin
  PowerShell := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
  Arguments := '-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' +
    ExpandConstant('{tmp}\Remote-Update.ps1') + '"';
  if CheckOnly then Arguments := Arguments + ' -CheckOnly';
  Result := Exec(PowerShell, Arguments, ExpandConstant('{tmp}'),
    SW_HIDE, ewWaitUntilTerminated, ExitCode);
end;

procedure CancelButtonClick(CurPageID: Integer; var Cancel, Confirm: Boolean);
begin
  if RemoteDeployFinished then Confirm := False;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  ExitCode: Integer;
begin
  Result := True;
  if WizardSilent or (CurPageID <> RemoteDeployPage.ID) or
     (not RemoteDeployPage.Values[0]) then Exit;

  Result := False;
  if MsgBox(CustomMessage('RemoteDeployConfirm'), mbConfirmation, MB_YESNO) <> IDYES then Exit;

  WizardForm.NextButton.Enabled := False;
  WizardForm.BackButton.Enabled := False;
  WizardForm.CancelButton.Enabled := False;
  try
    try
      ExtractTemporaryFiles('{tmp}\remote-assets\*');
      ExtractTemporaryFile('Remote-Update.ps1');
      if not RunRemoteDeploy(True, ExitCode) or (ExitCode <> 0) then
      begin
        MsgBox(CustomMessage('RemoteDeployPreflightFailed'), mbError, MB_OK);
        Exit;
      end;
    except
      MsgBox(CustomMessage('RemoteDeployFailed') + #13#10 + GetExceptionMessage, mbError, MB_OK);
      Exit;
    end;

    // The VNC session may disconnect from this point on.
    // The updater handles service recovery and logs its result.
    try
      if RunRemoteDeploy(False, ExitCode) then
        Log('Remote deployment completed with updater exit code ' + IntToStr(ExitCode))
      else
        Log('Remote deployment could not launch the updater. Windows error ' + IntToStr(ExitCode));
    except
      Log('Remote deployment failed: ' + GetExceptionMessage);
    end;
    RemoteDeployFinished := True;
  finally
    WizardForm.NextButton.Enabled := True;
    WizardForm.BackButton.Enabled := True;
    WizardForm.CancelButton.Enabled := True;
  end;
  if RemoteDeployFinished then WizardForm.Close;
end;

var
SelectedTasks: String;
Fullpassword: STring;

// Importing LoadSkin API from ISSkin.DLL
//procedure LoadSkin(lpszPath: String; lpszIniFileName: String);
//external 'LoadSkin@files:isskin.dll stdcall';
// Importing UnloadSkin API from ISSkin.DLL
//procedure UnloadSkin();
//external 'UnloadSkin@files:isskin.dll stdcall';
// Importing ShowWindow Windows API from User32.DLL
function ShowWindow(hWnd: Integer; uType: Integer): Integer;
external 'ShowWindow@user32.dll stdcall';

function IsTaskChecked(Taskname: String): Boolean;
begin
  Log('SelectedTasks='+SelectedTasks);
  if CompareStr(SelectedTasks, '?') <> 0 then
    Result := (Pos(Taskname, SelectedTasks) > 0)
  else
  begin
    // default if not set through inf file
    Result := false;
    case Taskname of
    'desktopicon':
      Result := true;
    'associate':
      Result := true;
  end;
  end;
end;

function ExistingViewerOptions: Boolean;
begin
  Result := FileExists(ExpandConstant('{app}\options.vnc'));
end;

function InitializeSetup(): Boolean;
begin
   //ExtractTemporaryFile('Vista.cjstyles');
   //LoadSkin(ExpandConstant('{tmp}\Vista.cjstyles'), '');
   Result := True;
end;

procedure DeinitializeSetup();
begin
   // Hide Window before unloading skin so user does not get
   // a glimpse of an unskinned window before it is closed.
   ShowWindow(StrToInt(ExpandConstant('{wizardhwnd}')), 0);
   //UnloadSkin();
end;

procedure DonateImageOnClick(Sender: TObject);
var
  ErrorCode: Integer;
begin
  ShellExecAsOriginalUser('open', 'https://www.paypal.com/donate/?hosted_button_id=33JBVEGHJNRUC', '', '', SW_SHOWNORMAL, ewNoWait, ErrorCode);
end;

<event('InitializeWizard')>
procedure IsDonateAndMailInitializeWizard;
var
  ImageFileName: String;
  DonateImage, MailImage: TBitmapImage;
  BevelTop: Integer;
begin
  if WizardSilent then
    Exit;

  ImageFileName := ExpandConstant('{tmp}\isdonate.bmp');
  ExtractTemporaryFile(ExtractFileName(ImageFileName));

  DonateImage := TBitmapImage.Create(WizardForm);
  DonateImage.AutoSize := True;
  DonateImage.Bitmap.LoadFromFile(ImageFileName);
  DonateImage.Hint := CustomMessage('IsDonateAndMailDonateHint');
  DonateImage.ShowHint := True;
  DonateImage.Anchors := [akLeft, akBottom];
  BevelTop := WizardForm.Bevel.Top;
  DonateImage.Top := BevelTop + (WizardForm.ClientHeight - BevelTop - DonateImage.Bitmap.Height) div 2;
  DonateImage.Left := DonateImage.Top - BevelTop;
  DonateImage.Cursor := crHand;
  DonateImage.OnClick := @DonateImageOnClick;
  DonateImage.Parent := WizardForm;
end;

function RunHidden(const FileName, Params: String): Boolean;
var
  ResultCode: Integer;
begin
  Result := Exec(FileName, Params, '', SW_HIDE, ewWaitUntilTerminated, ResultCode) and (ResultCode = 0);
  if not Result then
    Log('Command failed (' + IntToStr(ResultCode) + '): ' + FileName + ' ' + Params);
end;

// The SYSTEM service trusts {commonappdata}\UltraVNC\*.ini, so a folder or ini
// planted there by a non-admin must not be reused. Exit code 0 only when the
// folder and every ini in it are owned by SYSTEM, Administrators, TrustedInstaller
// or the installing admin, are not reparse points, and no other account can
// write to an ini.
function IsSharedConfigDirTrusted(const Dir: String): Boolean;
var
  ScriptFile, Script: String;
begin
  ScriptFile := ExpandConstant('{tmp}\uvnc_check_config_acl.ps1');
  Script :=
    'param([string]$Dir)' + #13#10 +
    '$ErrorActionPreference = "Stop"' + #13#10 +
    '$sidType = [System.Security.Principal.SecurityIdentifier]' + #13#10 +
    '$trusted = @("S-1-5-18", "S-1-5-32-544", "S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464", [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value)' + #13#10 +
    '# WriteData, AppendData, WriteEA, DeleteChild, Delete, WriteDAC, WriteOwner, GenericAll, GenericWrite' + #13#10 +
    '$writeMask = 0x500D0056' + #13#10 +
    'function Test-Owner([string]$Path) {' + #13#10 +
    '  $item = Get-Item -LiteralPath $Path -Force' + #13#10 +
    '  if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) { return $false }' + #13#10 +
    '  return ($trusted -contains (Get-Acl -LiteralPath $Path).GetOwner($sidType).Value)' + #13#10 +
    '}' + #13#10 +
    'function Test-NoForeignWrite([string]$Path) {' + #13#10 +
    '  foreach ($ace in (Get-Acl -LiteralPath $Path).GetAccessRules($true, $true, $sidType)) {' + #13#10 +
    '    if ($ace.AccessControlType -ne [System.Security.AccessControl.AccessControlType]::Allow) { continue }' + #13#10 +
    '    if ($ace.PropagationFlags -band [System.Security.AccessControl.PropagationFlags]::InheritOnly) { continue }' + #13#10 +
    '    if ($trusted -contains $ace.IdentityReference.Value) { continue }' + #13#10 +
    '    if ([int64]$ace.FileSystemRights -band $writeMask) { return $false }' + #13#10 +
    '  }' + #13#10 +
    '  return $true' + #13#10 +
    '}' + #13#10 +
    'try {' + #13#10 +
    '  if (-not (Test-Owner $Dir)) { exit 1 }' + #13#10 +
    '  foreach ($ini in Get-ChildItem -LiteralPath $Dir -Filter *.ini -Force) {' + #13#10 +
    '    if (-not (Test-Owner $ini.FullName) -or -not (Test-NoForeignWrite $ini.FullName)) { exit 1 }' + #13#10 +
    '  }' + #13#10 +
    '  exit 0' + #13#10 +
    '} catch { exit 1 }' + #13#10;
  Result := SaveStringToFile(ScriptFile, Script, False) and
    RunHidden(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'),
      '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File ' + AddQuotes(ScriptFile) + ' -Dir ' + AddQuotes(Dir));
end;

// Moves an untrusted {commonappdata}\UltraVNC aside, then (re)creates it with a
// protected ACL: SYSTEM and Administrators full control, Users read-only.
// Returns an empty string on success, otherwise the error to show.
function SecureSharedConfigDir: String;
var
  Dir, Quarantine, Icacls: String;
begin
  Result := '';
  Dir := ExpandConstant('{commonappdata}\UltraVNC');
  Icacls := ExpandConstant('{sys}\icacls.exe');

  if (DirExists(Dir) or FileExists(Dir)) and not IsSharedConfigDirTrusted(Dir) then
  begin
    Quarantine := Dir + '.untrusted-' + GetDateTimeString('yyyymmddhhnnss', #0, #0);
    if not RenameFile(Dir, Quarantine) then
    begin
      Result := Dir + ' was created or can be modified by a non-administrator account and could not be moved aside. Remove it and run Setup again.';
      Log(Result);
      Exit;
    end;
    Log('Untrusted ProgramData configuration moved to ' + Quarantine);
  end;

  if not DirExists(Dir) and not CreateDir(Dir) then
  begin
    Result := 'Failed to create ' + Dir;
    Log(Result);
    Exit;
  end;

  if not RunHidden(Icacls, AddQuotes(Dir) + ' /reset /T /C /L /Q') or
     not RunHidden(Icacls, AddQuotes(Dir) + ' /inheritance:r /grant:r *S-1-5-18:(OI)(CI)F *S-1-5-32-544:(OI)(CI)F *S-1-5-32-545:(OI)(CI)RX /L /Q') or
     not RunHidden(Icacls, AddQuotes(Dir) + ' /setowner *S-1-5-32-544 /T /C /L /Q') then
  begin
    Result := 'Failed to secure the permissions of ' + Dir;
    Log(Result);
  end;
end;

type
  TServiceStatus = record
    ServiceType, CurrentState, ControlsAccepted, Win32ExitCode,
      ServiceSpecificExitCode, CheckPoint, WaitHint: Cardinal;
  end;

function OpenServiceManager(Machine, Database: LongWord; Access: Cardinal): THandle;
  external 'OpenSCManagerW@advapi32.dll stdcall';
function OpenNamedService(Manager: THandle; Name: String; Access: Cardinal): THandle;
  external 'OpenServiceW@advapi32.dll stdcall';
function QueryServiceState(Service: THandle; var Status: TServiceStatus): Boolean;
  external 'QueryServiceStatus@advapi32.dll stdcall';
function ControlNamedService(Service: THandle; Control: Cardinal; var Status: TServiceStatus): Boolean;
  external 'ControlService@advapi32.dll stdcall';
function CloseService(Handle: THandle): Boolean;
  external 'CloseServiceHandle@advapi32.dll stdcall';
const
  ServiceStopped = 1;
  ServiceStopPending = 3;
  ErrorServiceMissing = 1060;
  ErrorServiceInactive = 1062;
  ErrorServiceMarkedForDelete = 1072;
  ErrorTimeout = 1460;

function StopExistingService(Name: String): Cardinal;
var
  Manager, Service: THandle;
  Status: TServiceStatus;
  I: Integer;
begin
  Result := 0;
  Manager := OpenServiceManager(0, 0, 1);
  if Manager = 0 then
  begin
    Result := DLLGetLastError;
    Exit;
  end;
  try
    Service := OpenNamedService(Manager, Name, $24);
    if Service = 0 then
    begin
      Result := DLLGetLastError;
      if (Result = ErrorServiceMissing) or (Result = ErrorServiceMarkedForDelete) then
      begin
        Log('UltraVNC service is absent or being removed: ' + IntToStr(Result));
        Result := 0;
      end;
      Exit;
    end;
    try
      if not QueryServiceState(Service, Status) then
      begin
        Result := DLLGetLastError;
        Exit;
      end;
      if Status.CurrentState = ServiceStopped then
      begin
        Log('UltraVNC service is already stopped.');
        Exit;
      end;
      if Status.CurrentState <> ServiceStopPending then
      begin
        if not ControlNamedService(Service, 1, Status) then
        begin
          Result := DLLGetLastError;
          if Result = ErrorServiceInactive then Result := 0;
          Exit;
        end;
      end;
      for I := 1 to 80 do
      begin
        if not QueryServiceState(Service, Status) then
        begin
          Result := DLLGetLastError;
          Exit;
        end;
        if Status.CurrentState = ServiceStopped then Exit;
        Sleep(250);
      end;
      Result := ErrorTimeout;
    finally
      CloseService(Service);
    end;
  finally
    CloseService(Manager);
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  ErrorCode: Cardinal;
begin
  Result := SecureSharedConfigDir;
  if (Result <> '') or (not WizardIsComponentSelected('UltraVNC_Server')) then Exit;
  ErrorCode := StopExistingService('uvnc_service');
  if ErrorCode <> 0 then
  begin
    Log('Could not stop the UltraVNC service. Windows error ' + IntToStr(ErrorCode));
    Result := CustomMessage('StopExistingFailed') + ' (' + IntToStr(ErrorCode) + ')';
  end;
end;


procedure CurStepChanged(CurStep: TSetupStep);
var
  SourceFile, TargetDir, TargetFile: String;
begin
  // Check if we're at the "PostInstall" step
  if CurStep = ssInstall then
  begin
    SourceFile := ExpandConstant('{app}\ultravnc.ini');
    TargetDir := ExpandConstant('{commonappdata}\UltraVNC');
    TargetFile := TargetDir + '\ultravnc.ini';

    // Check if the source file exists
    if FileExists(SourceFile) then
    begin
      // Check if the target file already exists
      if not FileExists(TargetFile) then
      begin
        // Ensure the target directory exists
        if not DirExists(TargetDir) then
        begin
          if not CreateDir(TargetDir) then
          begin
            //MsgBox('Failed to create target directory: ' + TargetDir, mbError, MB_OK);
            Exit;
          end;
        end;

        // Copy the file to the destination
        if not FileCopy(SourceFile, TargetFile, False) then
        begin
          //MsgBox('Failed to copy "' + SourceFile + '" to "' + TargetFile + '".', mbError, MB_OK);
        end
        else
        begin
          //MsgBox('File "' + SourceFile + '" successfully copied to "' + TargetFile + '".', mbInformation, MB_OK);
        end;
      end
      else
      begin
        //MsgBox('Target file "' + TargetFile + '" already exists. Skipping copy.', mbInformation, MB_OK);
      end;
    end
    else
    begin
      //MsgBox('Source file "' + SourceFile + '" does not exist.', mbInformation, MB_OK);
    end;
  end;
end;

procedure SetupDefaultConfig;
var
  DefaultConfigFile, SharedConfigFile: String;
begin
  // Only copy default configuration to ProgramData if no config exists there
  // This preserves existing working configurations
  DefaultConfigFile := ExpandConstant('{app}\ultravnc.ini');
  SharedConfigFile := ExpandConstant('{commonappdata}\UltraVNC\ultravnc.ini');

  // An existing config is only kept once SecureSharedConfigDir has vetted it
  if SecureSharedConfigDir <> '' then
    Exit;

  // Check if ProgramData config already exists
  if FileExists(SharedConfigFile) then
  begin
    Log('ProgramData configuration already exists, preserving existing settings');
    Exit;
  end;

  // No ProgramData config exists, create directory and copy default
  if not DirExists(ExpandConstant('{commonappdata}\UltraVNC')) then
  begin
    if CreateDir(ExpandConstant('{commonappdata}\UltraVNC')) then
    begin
      Log('Created UltraVNC directory in ProgramData');
    end
    else
    begin
      Log('Failed to create UltraVNC directory in ProgramData');
      Exit;
    end;
  end;

  // Copy default config to ProgramData (only if no config exists)
  if FileExists(DefaultConfigFile) then
  begin
    if FileCopy(DefaultConfigFile, SharedConfigFile, False) then
    begin
      Log('Default configuration copied to ProgramData: ' + SharedConfigFile);
    end
    else
    begin
      Log('Failed to copy default config to ProgramData: ' + SharedConfigFile);
    end;
  end
  else
  begin
    Log('No default config file found in app folder');
  end;
end;

procedure UpdateConfigPassword;
var
  SharedConfigFile, AppConfigFile: String;
begin
  // Only update password if no existing ProgramData config exists
  // This preserves existing passwords during upgrades
  SharedConfigFile := ExpandConstant('{commonappdata}\UltraVNC\ultravnc.ini');
  AppConfigFile := ExpandConstant('{app}\ultravnc.ini');

  // An existing config is only kept once SecureSharedConfigDir has vetted it
  if SecureSharedConfigDir <> '' then
    Exit;

  // Check if ProgramData config already exists
  if FileExists(SharedConfigFile) then
  begin
    Log('ProgramData configuration already exists, preserving existing password');

    // Clean up: remove old config from app folder since we have working ProgramData config
    if FileExists(AppConfigFile) then
    begin
      if DeleteFile(AppConfigFile) then
      begin
        Log('Removed old config file from app folder: ' + AppConfigFile);
      end
      else
      begin
        Log('Failed to remove old config file from app folder: ' + AppConfigFile);
      end;
    end;

    Exit;
  end;

  // No ProgramData config exists, create directory and copy password
  if not DirExists(ExpandConstant('{commonappdata}\UltraVNC')) then
  begin
    if CreateDir(ExpandConstant('{commonappdata}\UltraVNC')) then
    begin
      Log('Created UltraVNC directory in ProgramData');
    end
    else
    begin
      Log('Failed to create UltraVNC directory in ProgramData');
      Exit;
    end;
  end;

  // setpasswd.exe updates the file in its current directory (app folder)
  // We need to copy the updated file to ProgramData (only for fresh installs)
  if FileExists(ExpandConstant('{app}\ultravnc.ini')) then
  begin
    if FileCopy(ExpandConstant('{app}\ultravnc.ini'), SharedConfigFile, False) then
    begin
      Log('Password copied to shared config: ' + SharedConfigFile);

      // Clean up: remove temporary app config after copying to ProgramData
      if DeleteFile(ExpandConstant('{app}\ultravnc.ini')) then
      begin
        Log('Removed temporary config file from app folder after setup');
      end
      else
      begin
        Log('Failed to remove temporary config file from app folder');
      end;
    end
    else
    begin
      Log('Failed to copy password to shared config: ' + SharedConfigFile);
    end;
  end
  else
  begin
    Log('No ultravnc.ini found in app folder to copy password from');
  end;
end;

procedure SetElevationBit(Filename: string);
var
  Buffer: string;
  Stream: TStream;
begin
  Filename := ExpandConstant(Filename);
  Log('Setting elevation bit for ' + Filename);

  Stream := TFileStream.Create(FileName, fmOpenReadWrite);
  try
    Stream.Seek(21, soFromBeginning);
    SetLength(Buffer, 1);
    Stream.ReadBuffer(Buffer, 1);
    Buffer[1] := Chr(Ord(Buffer[1]) or $20);
    Stream.Seek(-1, soFromCurrent);
    Stream.WriteBuffer(Buffer, 1);
  finally
    Stream.Free;
  end;
end;

[Dirs]
Name: "{userappdata}\UltraVNC"; Components: UltraVNC_Viewer; Check: not ExistingViewerOptions

[InnoIDE_Settings]
LogFileOverwrite=false
