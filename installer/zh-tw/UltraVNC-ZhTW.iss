#define MyAppName          "UltraVNC"
#define MyAppID            "Ultravnc2"
#define MyAppPublisher     "uvnc"
#define MyAppCopyright     "Copyright © 2002-2026 UltraVNC Team Members. All Rights Reserved."
#define MyAppPublisherURL  "https://uvnc.com/"
#define MyAppSupportURL    "https://forum.uvnc.com/"
#define MyAppUpdatesURL    "https://github.com/eric2100/UltraVNC/releases"
#define Major
#define Minor
#define Rev
#define Build
#define MyAppVersion GetVersionComponents('64\xp\winvnc.exe', Major, Minor, Rev, Build)
#define MyAppOutputVersion Str(Major) + Str(Minor) + Str(Rev) + Str(Build)


[Setup]
AppName=UltraVNC 1.8.4.8-dev-3 非官方・流浪翰自製加強版
AppVersion=1.8.4.8-dev-3
VersionInfoVersion={#MyAppVersion}
AppVerName=UltraVNC 1.8.4.8-dev-3 非官方・流浪翰自製加強版


AppPublisher=流浪翰
AppCopyright={#MyAppCopyright}
AppPublisherURL=https://github.com/eric2100/UltraVNC/tree/zh-tw-enhanced
AppSupportURL={#MyAppSupportURL}
AppUpdatesURL={#MyAppUpdatesURL}


DefaultDirName={pf}\{#MyAppPublisher}\{#MyAppName}
DefaultGroupName={#MyAppName}

DisableStartupPrompt=true
DisableReadyPage=false
ChangesAssociations=true
PrivilegesRequired=admin
AppID={#MyAppID}
UninstallRestartComputer=false
DirExistsWarning=no
OutputDir=setupfile
OutputBaseFilename=UltraVNC-1.8.4.8-dev-3-x64-zh-TW-Enhanced-Setup
SetupLogging=yes
UserInfoPage=false
ShowLanguageDialog=yes
LanguageDetectionMethod=none
UsePreviousLanguage=no
AllowUNCPath=false
Compression=lzma/Ultra
AlwaysRestart=false
CloseApplications=yes
VersionInfoDescription=UltraVNC 1.8.4.8-dev-3 非官方・流浪翰自製加強版
WizardStyle=modern dynamic windows11 hidebevels
WizardSizePercent=140,128
WizardResizable=no
WizardBackColor=#F7FAFA
WizardBackColorDynamicDark=#161F23
WizardImageBackColor=#071B23
WizardImageBackColorDynamicDark=#071B23
SetupIconFile=icon\UltraVNC.ico
WizardImageFile=art\remote-desktops.png
WizardImageFileDynamicDark=art\remote-desktops.png
WizardSmallImageFile=art\setup-symbol.png
WizardSmallImageFileDynamicDark=art\setup-symbol.png
WizardSmallImageBackColor=#F7FAFA
WizardSmallImageBackColorDynamicDark=#161F23
InfoAfterFile=text\Info.txt
InfoBeforeFile=text\Changes.txt
LicenseFile=text\Licence.txt
InternalCompressLevel=Ultra
SolidCompression=true
VersionInfoCompany=流浪翰
VersionInfoCopyright={#MyAppCopyright}
VersionInfoProductName={#MyAppName}
VersionInfoProductVersion={#MyAppVersion}
VersionInfoProductTextVersion=1.8.4.8-dev-3
UninstallDisplayName=UltraVNC 非官方・流浪翰自製加強版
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
zhtw.CheckEnhanced=檢查 UltraVNC 更新
en.CheckEnhanced=Check for UltraVNC updates
zhtw.ConfigureEnhanced=UltraVNC 自動更新設定
en.ConfigureEnhanced=UltraVNC automatic update settings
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
zhtw.SetupEdition=非官方・流浪翰自製加強版　1.8.4.8-dev-3 x64
en.SetupEdition=Unofficial Traditional Chinese Edition by 流浪翰  •  1.8.4.8-dev-3 x64
de.SetupEdition=Inoffizielle chinesische Ausgabe von 流浪翰  •  1.8.4.8-dev-3 x64
fr.SetupEdition=Édition chinoise non officielle de 流浪翰  •  1.8.4.8-dev-3 x64
it.SetupEdition=Edizione cinese non ufficiale di 流浪翰  •  1.8.4.8-dev-3 x64
zhtw.InstallModeTitle=選擇安裝方式
en.InstallModeTitle=Choose how to install
de.InstallModeTitle=Installationsart wählen
fr.InstallModeTitle=Choisir le mode d’installation
it.InstallModeTitle=Scegli la modalità di installazione
zhtw.StandardInstallTitle=一般安裝 (&G)
en.StandardInstallTitle=&Standard installation
de.StandardInstallTitle=&Standardinstallation
fr.StandardInstallTitle=Installation &standard
it.StandardInstallTitle=Installazione &standard
zhtw.StandardInstallDescription=安裝或更新本機的 UltraVNC，可選擇伺服器、檢視器或中繼器。
en.StandardInstallDescription=Install or update UltraVNC on this PC. Choose the server, viewer, or repeater.
de.StandardInstallDescription=UltraVNC auf diesem PC installieren oder aktualisieren. Wählen Sie Server, Viewer oder Repeater.
fr.StandardInstallDescription=Installer ou mettre à jour UltraVNC sur ce PC. Choisissez le serveur, la visionneuse ou le relais.
it.StandardInstallDescription=Installa o aggiorna UltraVNC su questo PC. Scegli il server, il visualizzatore o il ripetitore.
zhtw.RemoteDeployTitle=遠端更新部署 (&R)
en.RemoteDeployTitle=&Remote update
de.RemoteDeployTitle=&Remote-Update
fr.RemoteDeployTitle=Mise à jour à &distance
it.RemoteDeployTitle=Aggiornamento &remoto
zhtw.RemoteDeployDescription=在被控端更新既有的 UltraVNC 服務並保留設定。
en.RemoteDeployDescription=Update the existing UltraVNC service on this PC and keep its settings.
de.RemoteDeployDescription=Den vorhandenen UltraVNC-Dienst auf diesem PC aktualisieren und seine Einstellungen behalten.
fr.RemoteDeployDescription=Mettre à jour le service UltraVNC installé sur ce PC et conserver ses réglages.
it.RemoteDeployDescription=Aggiorna il servizio UltraVNC esistente su questo PC e mantieni le impostazioni.
zhtw.RemoteDeployReconnect=更新時 VNC 會暫時斷線。服務恢復後，安裝程式會自動關閉，請用原本的位址重新連線。
en.RemoteDeployReconnect=VNC will disconnect briefly. Setup closes automatically when the service is ready. Reconnect using the same address.
de.RemoteDeployReconnect=Die VNC-Verbindung wird kurz getrennt. Stellen Sie sie nach dem Neustart des Dienstes wieder her.
fr.RemoteDeployReconnect=La connexion VNC sera brièvement interrompue. Reconnectez-vous après le redémarrage du service.
it.RemoteDeployReconnect=La connessione VNC si interromperà per breve tempo. Riconnettiti dopo il riavvio del servizio.
zhtw.RemoteDeployStart=開始更新 (&U)
en.RemoteDeployStart=Start &update
de.RemoteDeployStart=&Update starten
fr.RemoteDeployStart=&Démarrer la mise à jour
it.RemoteDeployStart=&Avvia aggiornamento
zhtw.RemoteDeployConfirm=更新會暫時中斷 VNC 連線。被控端會繼續更新並重新啟動服務。確定開始更新？
en.RemoteDeployConfirm=The VNC connection will briefly drop. Setup will continue on this computer and restart the service. Start the update?
zhtw.RemoteDeployPreflightFailed=無法排定背景更新。請確認已安裝 UltraVNC 1.8.4.8 或相容的上一版自製版，且 UltraVNC 服務與 Windows 工作排程器已啟用。錯誤碼 %1。
en.RemoteDeployPreflightFailed=Could not start the background update. Verify that UltraVNC 1.8.4.8 or a compatible previous custom edition is installed and that the UltraVNC and Task Scheduler services are enabled. Error code %1.
zhtw.RemoteDeployFailed=無法準備遠端更新。
en.RemoteDeployFailed=Could not prepare the remote update.
zhtw.RemoteProgressTitle=正在更新 UltraVNC
en.RemoteProgressTitle=Updating UltraVNC
zhtw.RemoteProgressDetail=服務重啟後重新連線，即可查看更新結果。
en.RemoteProgressDetail=Reconnect after the service restarts to see the update result.
zhtw.RemoteProgressPreparing=正在準備並驗證更新檔案…
en.RemoteProgressPreparing=Preparing and verifying the update files…
zhtw.RemoteProgressStopping=正在停止 UltraVNC 服務…
en.RemoteProgressStopping=Stopping the UltraVNC service…
zhtw.RemoteProgressInstalling=正在替換程式檔案…
en.RemoteProgressInstalling=Replacing application files…
zhtw.RemoteProgressStarting=正在啟動服務並檢查監聽連接埠…
en.RemoteProgressStarting=Starting the service and checking its listening ports…
zhtw.RemoteProgressReady=UltraVNC 服務已重新啟動。請用原本的位址重新連線。
en.RemoteProgressReady=The UltraVNC service has restarted. Reconnect using the same address.
zhtw.RemoteProgressFailed=請查看 UltraVNC 安裝目錄中最新的 update-backup-* 資料夾內的 update.log。
en.RemoteProgressFailed=See update.log in the newest update-backup-* folder inside the UltraVNC installation directory.
zhtw.RemoteProgressTimedOut=背景工作尚未回報結果。請查看更新記錄，再決定是否重試。
zhtw.RemoteResultReadyTitle=遠端更新已完成
zhtw.RemoteResultFailedTitle=遠端更新未完成
zhtw.RemoteResultPendingTitle=更新仍在背景執行
zhtw.RemoteResultBack=返回安裝選項 (&B)
en.RemoteProgressTimedOut=The background task has not reported a result. Check the update log before retrying.
en.RemoteResultReadyTitle=Remote update complete
en.RemoteResultFailedTitle=Remote update did not finish
en.RemoteResultPendingTitle=Update is still running
en.RemoteResultBack=&Back to installation options
de.RemoteDeployConfirm=Die VNC-Verbindung wird kurz getrennt. Das Update läuft auf diesem PC weiter und startet den Dienst neu. Update starten?
fr.RemoteDeployConfirm=La connexion VNC sera brièvement interrompue. La mise à jour continuera sur ce PC et redémarrera le service. Démarrer la mise à jour ?
it.RemoteDeployConfirm=La connessione VNC si interromperà per breve tempo. L’aggiornamento continuerà su questo PC e riavvierà il servizio. Avviare l’aggiornamento?
de.RemoteDeployPreflightFailed=Das Hintergrund-Update konnte nicht gestartet werden. Prüfen Sie UltraVNC 1.8.4.8 oder eine kompatible vorherige Sonderausgabe, den UltraVNC-Dienst und die Windows-Aufgabenplanung. Fehlercode %1.
fr.RemoteDeployPreflightFailed=Impossible de lancer la mise à jour en arrière-plan. Vérifiez qu’UltraVNC 1.8.4.8 ou une édition personnalisée antérieure compatible est installé et que le service UltraVNC et le Planificateur de tâches sont activés. Code %1.
it.RemoteDeployPreflightFailed=Impossibile avviare l’aggiornamento in background. Verifica che UltraVNC 1.8.4.8 o una precedente edizione personalizzata compatibile sia installato e che il servizio UltraVNC e l’Utilità di pianificazione siano attivi. Codice %1.
de.RemoteDeployFailed=Das Remote-Update konnte nicht vorbereitet werden.
de.RemoteProgressTitle=UltraVNC wird aktualisiert
de.RemoteProgressDetail=Nach dem Neustart des Dienstes können Sie das Ergebnis über die VNC-Verbindung sehen.
de.RemoteProgressPreparing=Update-Dateien werden vorbereitet und überprüft…
de.RemoteProgressStopping=UltraVNC-Dienst wird beendet…
de.RemoteProgressInstalling=Programmdateien werden ersetzt…
de.RemoteProgressStarting=Dienst wird neu gestartet und Listener werden überprüft…
de.RemoteProgressReady=Der UltraVNC-Dienst wurde neu gestartet. Stellen Sie die Verbindung mit derselben Adresse her.
de.RemoteProgressFailed=Prüfen Sie update.log im neuesten Ordner update-backup-* im UltraVNC-Installationsordner.
de.RemoteProgressTimedOut=Der Hintergrundtask hat noch kein Ergebnis gemeldet. Prüfen Sie das Update-Protokoll vor einem erneuten Versuch.
de.RemoteResultReadyTitle=Remote-Update abgeschlossen
de.RemoteResultFailedTitle=Remote-Update fehlgeschlagen
de.RemoteResultPendingTitle=Update läuft im Hintergrund
de.RemoteResultBack=&Zurück zu den Installationsoptionen
fr.RemoteDeployFailed=Impossible de préparer la mise à jour à distance.
fr.RemoteProgressTitle=Mise à jour d’UltraVNC
fr.RemoteProgressDetail=Reconnectez-vous après le redémarrage du service pour voir le résultat.
fr.RemoteProgressPreparing=Préparation et vérification des fichiers de mise à jour…
fr.RemoteProgressStopping=Arrêt du service UltraVNC…
fr.RemoteProgressInstalling=Remplacement des fichiers du programme…
fr.RemoteProgressStarting=Redémarrage du service et vérification des ports d’écoute…
fr.RemoteProgressReady=Le service UltraVNC a redémarré. Reconnectez-vous avec la même adresse.
fr.RemoteProgressFailed=Consultez update.log dans le dossier update-backup-* le plus récent du répertoire d’installation UltraVNC.
fr.RemoteProgressTimedOut=La tâche en arrière-plan n’a encore signalé aucun résultat. Consultez le journal avant de réessayer.
fr.RemoteResultReadyTitle=Mise à jour terminée
fr.RemoteResultFailedTitle=Échec de la mise à jour
fr.RemoteResultPendingTitle=Mise à jour en arrière-plan
fr.RemoteResultBack=&Retour aux options d’installation
it.RemoteDeployFailed=Impossibile preparare l’aggiornamento remoto.
it.RemoteProgressTitle=Aggiornamento di UltraVNC
it.RemoteProgressDetail=Riconnettiti dopo il riavvio del servizio per vedere il risultato.
it.RemoteProgressPreparing=Preparazione e verifica dei file di aggiornamento…
it.RemoteProgressStopping=Arresto del servizio UltraVNC…
it.RemoteProgressInstalling=Sostituzione dei file del programma…
it.RemoteProgressStarting=Riavvio del servizio e verifica delle porte in ascolto…
it.RemoteProgressReady=Il servizio UltraVNC è stato riavviato. Riconnettiti usando lo stesso indirizzo.
it.RemoteProgressFailed=Controlla update.log nella cartella update-backup-* più recente della directory di installazione di UltraVNC.
it.RemoteProgressTimedOut=L’operazione in background non ha ancora restituito un risultato. Controlla il registro prima di riprovare.
it.RemoteResultReadyTitle=Aggiornamento completato
it.RemoteResultFailedTitle=Aggiornamento non riuscito
it.RemoteResultPendingTitle=Aggiornamento in background
it.RemoteResultBack=&Torna alle opzioni di installazione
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
zhtw.SupportUltraVNC=支持 UltraVNC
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
en.SupportUltraVNC=Support UltraVNC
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
de.SupportUltraVNC=UltraVNC unterstützen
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
fr.SupportUltraVNC=Soutenir UltraVNC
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
it.SupportUltraVNC=Sostieni UltraVNC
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
Source: "64\xp\Update-Check.ps1"; DestDir: "{app}"; Components: UltraVNC_Server or UltraVNC_Viewer; Flags: ignoreversion
Source: "64\xp\Secure-Settings.ps1"; DestDir: "{app}"; Components: UltraVNC_Server or UltraVNC_Viewer; Flags: ignoreversion
Source: "64\xp\Set-SecureServer.ps1"; DestDir: "{app}"; Components: UltraVNC_Server or UltraVNC_Viewer; Flags: ignoreversion
Source: "64\xp\Start-SecureViewer.ps1"; DestDir: "{app}"; Components: UltraVNC_Server or UltraVNC_Viewer; Flags: ignoreversion
Source: "payload.json"; DestDir: "{tmp}\remote-assets"; Flags: dontcopy
Source: "payload\*"; DestDir: "{tmp}\remote-assets\payload"; Flags: dontcopy recursesubdirs
Source: "art\remote-desktops.png"; Flags: dontcopy
; component independent files
Source: "download\isxdl.dll"; Flags: dontcopy
; Add the ISSkin DLL used for skinning Inno Setup installations.
; Add the Visual Style resource contains resources used for skinning,
; you can also use Microsoft Visual Styles (*.msstyles) resources.
Source: "icon\UltraVNC.ico"; Flags: dontcopy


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
Name: "{group}\UltraVNC 安全模式伺服器設定"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\Secure-Settings.ps1"" -Mode Server -TraditionalChinese"; WorkingDir: "{app}"; Components: UltraVNC_Server; Languages: zhtw; Flags: runminimized
Name: "{group}\UltraVNC secure server settings"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\Secure-Settings.ps1"" -Mode Server"; WorkingDir: "{app}"; Components: UltraVNC_Server; Languages: en de fr it; Flags: runminimized
Name: "{group}\UltraVNC 安全連線"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\Secure-Settings.ps1"" -Mode Viewer -TraditionalChinese"; WorkingDir: "{app}"; Components: UltraVNC_Viewer; Languages: zhtw; Flags: runminimized
Name: "{group}\UltraVNC secure Viewer"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\Secure-Settings.ps1"" -Mode Viewer"; WorkingDir: "{app}"; Components: UltraVNC_Viewer; Languages: en de fr it; Flags: runminimized
Name: "{group}\{cm:CheckEnhanced}"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\Update-Check.ps1"" -Mode Check"; WorkingDir: "{sys}"; Components: UltraVNC_Server or UltraVNC_Viewer; Languages: en de fr it; Flags: runminimized
Name: "{group}\{cm:CheckEnhanced}"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\Update-Check.ps1"" -Mode Check -TraditionalChinese"; WorkingDir: "{sys}"; Components: UltraVNC_Server or UltraVNC_Viewer; Languages: zhtw; Flags: runminimized
Name: "{group}\{cm:ConfigureEnhanced}"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\Update-Check.ps1"" -Mode Settings"; WorkingDir: "{sys}"; Components: UltraVNC_Server or UltraVNC_Viewer; Languages: en de fr it; Flags: runminimized
Name: "{group}\{cm:ConfigureEnhanced}"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\Update-Check.ps1"" -Mode Settings -TraditionalChinese"; WorkingDir: "{sys}"; Components: UltraVNC_Server or UltraVNC_Viewer; Languages: zhtw; Flags: runminimized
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
Filename: "{#MyAppUpdatesURL}"; Flags: nowait postinstall shellexec runasoriginaluser skipifsilent; Description: "{cm:ShowLatestVersions}"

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
  InstallModePage: TWizardPage;
  RemoteDeployRadio: TNewRadioButton;
  RemoteProgress: TOutputProgressWizardPage;
  RemoteHeading, RemoteDetail, RemotePhase: TNewStaticText;
  RemoteResultButton: TNewButton;
  RemoteJob: String;
  RemoteDeployFinished: Boolean;

procedure UpdateInstallModeButton(Sender: TObject);
begin
  if WizardForm.CurPageID <> InstallModePage.ID then Exit;
  if RemoteDeployRadio.Checked then
    WizardForm.NextButton.Caption := CustomMessage('RemoteDeployStart')
  else
    WizardForm.NextButton.Caption := SetupMessage(msgButtonNext);
end;

function AddWizardText(Page: TWizardPage; const Text: String;
  Left, Top, Width, FontSize: Integer; Emphasized: Boolean): TNewStaticText;
begin
  Result := TNewStaticText.Create(Page);
  Result.Parent := Page.Surface;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.ShowAccelChar := False;
  Result.Caption := Text;
  Result.SetBounds(Left, Top, Width, ScaleY(24));
  Result.Font.Size := FontSize;
  if Emphasized then Result.Font.Style := [fsBold];
  WizardForm.AdjustLabelHeight(Result);
end;

function AddModeOption(const Caption: String; Left, Top, Width: Integer): TNewRadioButton;
begin
  Result := TNewRadioButton.Create(InstallModePage);
  Result.Parent := InstallModePage.Surface;
  Result.SetBounds(Left, Top, Width, ScaleY(28));
  Result.Caption := Caption;
  Result.Font.Size := 12;
  Result.Font.Style := [fsBold];
  Result.OnClick := @UpdateInstallModeButton;
end;

procedure SupportButtonClick(Sender: TObject);
var
  ErrorCode: Integer;
begin
  ShellExecAsOriginalUser('open', 'https://www.paypal.com/donate/?hosted_button_id=33JBVEGHJNRUC',
    '', '', SW_SHOWNORMAL, ewNoWait, ErrorCode);
end;

procedure LayoutWizardHeader();
var
  Title, Description: TNewStaticText;
begin
  Title := WizardForm.PageNameLabel;
  Description := WizardForm.PageDescriptionLabel;
  Title.AutoSize := False;
  Title.WordWrap := True;
  Description.AutoSize := False;
  Description.WordWrap := True;
  Title.Left := Description.Left;
  Title.Width := Description.Width;
  Title.Font.Size := 12;
  WizardForm.AdjustLabelHeight(Title);
  Description.Top := Title.Top + Title.Height + ScaleY(4);
  WizardForm.AdjustLabelHeight(Description);
end;

procedure CloseRemoteResult(Sender: TObject);
begin
  RemoteResultButton.Hide;
  RemoteProgress.Hide;
  if RemoteDeployFinished then WizardForm.Close;
end;

procedure LayoutRemoteProgress();
begin
  WizardForm.AdjustLabelHeight(RemoteHeading);
  RemoteDetail.Top := RemoteHeading.Top + RemoteHeading.Height + ScaleY(8);
  WizardForm.AdjustLabelHeight(RemoteDetail);
  RemotePhase.Top := RemoteDetail.Top + RemoteDetail.Height + ScaleY(28);
  WizardForm.AdjustLabelHeight(RemotePhase);
  RemoteProgress.ProgressBar.Top := RemotePhase.Top + RemotePhase.Height + ScaleY(12);
end;

procedure UpdateRemotePhase(const MessageKey: String; Step: Integer);
begin
  RemotePhase.Caption := CustomMessage(MessageKey);
  LayoutRemoteProgress();
  RemoteProgress.SetProgress(Step, 5);
end;

procedure BuildRemoteProgress();
var
  ContentWidth: Integer;
begin
  RemoteProgress := CreateOutputProgressPage('UltraVNC', CustomMessage('SetupEdition'));
  RemoteProgress.Msg1Label.Hide;
  RemoteProgress.Msg2Label.Hide;
  ContentWidth := RemoteProgress.SurfaceWidth;
  if ContentWidth > ScaleX(520) then ContentWidth := ScaleX(520);
  RemoteHeading := AddWizardText(RemoteProgress, CustomMessage('RemoteProgressTitle'), 0,
    ScaleY(24), ContentWidth, 22, True);
  RemoteDetail := AddWizardText(RemoteProgress, CustomMessage('RemoteProgressDetail'), 0,
    ScaleY(24), ContentWidth, 11, False);
  RemotePhase := AddWizardText(RemoteProgress, CustomMessage('RemoteProgressPreparing'), 0,
    ScaleY(24), ContentWidth, 11, True);
  RemoteProgress.ProgressBar.SetBounds(0, 0, ContentWidth, ScaleY(14));
  LayoutRemoteProgress();

  RemoteResultButton := TNewButton.Create(WizardForm);
  RemoteResultButton.Parent := WizardForm;
  RemoteResultButton.Visible := False;
  RemoteResultButton.Default := True;
  RemoteResultButton.Anchors := [akRight, akBottom];
  RemoteResultButton.OnClick := @CloseRemoteResult;
end;

procedure ShowRemoteResult(const Heading, Detail: String; Succeeded: Boolean);
var
  ButtonWidth: Integer;
begin
  RemoteDeployFinished := Succeeded;
  RemoteHeading.Caption := Heading;
  RemoteDetail.Caption := Detail;
  RemotePhase.Hide;
  RemoteProgress.SetProgress(0, 0);
  LayoutRemoteProgress();
  if Succeeded then
    RemoteResultButton.Caption := SetupMessage(msgButtonFinish)
  else
    RemoteResultButton.Caption := CustomMessage('RemoteResultBack');
  ButtonWidth := WizardForm.CalculateButtonWidth([RemoteResultButton.Caption]);
  RemoteResultButton.SetBounds(
    WizardForm.CancelButton.Left + WizardForm.CancelButton.Width - ButtonWidth,
    WizardForm.CancelButton.Top, ButtonWidth, WizardForm.CancelButton.Height);
  RemoteResultButton.Show;
  WizardForm.ActiveControl := RemoteResultButton;
  // Only the READY result can finish unattended. Queue the existing Finish
  // handler after NextButtonClick returns, without affecting other windows.
  if Succeeded then
  begin
    Log('Remote update READY. Closing the completed wizard.');
    PostMessage(RemoteResultButton.Handle, $00F5, 0, 0);  // BM_CLICK
  end;
end;

procedure InitializeWizard();
var
  Artwork: TBitmapImage;
  StandardInstallRadio: TNewRadioButton;
  Heading, Description: TNewStaticText;
  Divider: TBevel;
  SupportButton: TNewButton;
  ContentLeft, ContentWidth, TextLeft, TextWidth, OptionTop: Integer;
  ServiceStartType: Cardinal;
begin
  InstallModePage := CreateCustomPage(wpWelcome, 'UltraVNC', CustomMessage('SetupEdition'));
  if WizardSilent then Exit;

  Artwork := TBitmapImage.Create(InstallModePage);
  Artwork.Parent := InstallModePage.Surface;
  Artwork.Stretch := True;
  Artwork.Height := InstallModePage.SurfaceHeight;
  Artwork.Width := Artwork.Height * 16 div 25;
  ExtractTemporaryFile('remote-desktops.png');
  Artwork.PngImage.LoadFromFile(ExpandConstant('{tmp}\remote-desktops.png'));

  ContentLeft := Artwork.Width + ScaleX(28);
  ContentWidth := InstallModePage.SurfaceWidth - ContentLeft - ScaleX(12);
  TextLeft := ContentLeft + ScaleX(22);
  TextWidth := ContentWidth - ScaleX(22);

  Heading := AddWizardText(InstallModePage, CustomMessage('InstallModeTitle'), ContentLeft, ScaleY(12),
    ContentWidth, 21, True);
  OptionTop := Heading.Top + Heading.Height + ScaleY(18);
  StandardInstallRadio := AddModeOption(CustomMessage('StandardInstallTitle'),
    ContentLeft, OptionTop, ContentWidth);
  Description := AddWizardText(InstallModePage, CustomMessage('StandardInstallDescription'), TextLeft,
    StandardInstallRadio.Top + StandardInstallRadio.Height + ScaleY(2), TextWidth, 10, False);

  Divider := TBevel.Create(InstallModePage);
  Divider.Parent := InstallModePage.Surface;
  Divider.Shape := bsTopLine;
  Divider.SetBounds(ContentLeft, Description.Top + Description.Height + ScaleY(16),
    ContentWidth, ScaleY(2));
  RemoteDeployRadio := AddModeOption(CustomMessage('RemoteDeployTitle'), ContentLeft,
    Divider.Top + ScaleY(16), ContentWidth);
  Description := AddWizardText(InstallModePage, CustomMessage('RemoteDeployDescription'), TextLeft,
    RemoteDeployRadio.Top + RemoteDeployRadio.Height + ScaleY(2), TextWidth, 10, False);
  AddWizardText(InstallModePage, CustomMessage('RemoteDeployReconnect'), TextLeft,
    Description.Top + Description.Height + ScaleY(8), TextWidth, 10, False);
  StandardInstallRadio.Checked := True;
  if (CompareText(ExpandConstant('{param:UPDATESOURCE|}'), 'github') = 0) and
     RegQueryDWordValue(HKLM, 'SYSTEM\CurrentControlSet\Services\uvnc_service', 'Start', ServiceStartType) and
     (ServiceStartType <> 4) then
    RemoteDeployRadio.Checked := True;

  BuildRemoteProgress();
  SupportButton := TNewButton.Create(WizardForm);
  SupportButton.Parent := WizardForm;
  SupportButton.Caption := CustomMessage('SupportUltraVNC');
  SupportButton.OnClick := @SupportButtonClick;
  SupportButton.SetBounds(ScaleX(16), WizardForm.CancelButton.Top,
    WizardForm.CalculateButtonWidth([SupportButton.Caption]), WizardForm.CancelButton.Height);
  SupportButton.Anchors := [akLeft, akBottom];
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if WizardSilent then Exit;
  LayoutWizardHeader();
  if CurPageID = InstallModePage.ID then
    UpdateInstallModeButton(InstallModePage);
end;

function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := WizardSilent and (PageID = InstallModePage.ID);
end;

procedure RemoteDeployOutput(const Line: String; const IsError, FirstLine: Boolean);
var
  Phase: String;
begin
  Log(Line);
  if IsError then Exit;
  if Pos('UVNC_JOB=', Line) = 1 then
    RemoteJob := Copy(Line, 10, Length(Line))
  else if Pos('UVNC_PHASE=', Line) = 1 then
  begin
    Phase := Copy(Line, 12, Length(Line));
    if Phase = 'STOPPING' then
      UpdateRemotePhase('RemoteProgressStopping', 2)
    else if Phase = 'INSTALLING' then
      UpdateRemotePhase('RemoteProgressInstalling', 3)
    else if Phase = 'STARTING' then
      UpdateRemotePhase('RemoteProgressStarting', 4)
    else if Phase = 'READY' then
      RemoteProgress.SetProgress(5, 5);
  end;
end;

function ValidRemoteJob(const Job: String): Boolean;
var
  Index: Integer;
begin
  Result := False;
  if (Length(Job) <> 54) or (Pos('UltraVNC-RemoteUpdate-', Job) <> 1) then Exit;
  for Index := 23 to Length(Job) do
    if Pos(Job[Index], '0123456789abcdef') = 0 then Exit;
  Result := True;
end;

function RunRemoteDeploy(const Options: String; var ExitCode: Integer): Boolean;
var
  Arguments: String;
  PowerShell: String;
begin
  PowerShell := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
  Arguments := '-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' +
    ExpandConstant('{tmp}\Remote-Update.ps1') + '"' + Options;
  Result := ExecAndLogOutput(PowerShell, Arguments, ExpandConstant('{tmp}'),
    SW_SHOWNORMAL, ewWaitUntilTerminated, ExitCode, @RemoteDeployOutput);
end;

procedure CancelButtonClick(CurPageID: Integer; var Cancel, Confirm: Boolean);
begin
  if RemoteDeployFinished then Confirm := False;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  ExitCode: Integer;
  ShowingResult: Boolean;
begin
  Result := True;
  if WizardSilent or (CurPageID <> InstallModePage.ID) then Exit;
  if not RemoteDeployRadio.Checked then Exit;

  Result := False;
  if MsgBox(CustomMessage('RemoteDeployConfirm'), mbConfirmation, MB_YESNO) <> IDYES then Exit;

  RemoteHeading.Caption := CustomMessage('RemoteProgressTitle');
  RemoteDetail.Caption := CustomMessage('RemoteProgressDetail');
  RemotePhase.Show;
  UpdateRemotePhase('RemoteProgressPreparing', 1);
  ShowingResult := False;
  RemoteProgress.Show;
  try
    try
      RemoteJob := '';
      ExtractTemporaryFiles('{tmp}\remote-assets\*');
      ExtractTemporaryFile('Remote-Update.ps1');
      if not RunRemoteDeploy('', ExitCode) or (ExitCode <> 0) or (not ValidRemoteJob(RemoteJob)) then
      begin
        Log('Could not start the background update. Error code ' + IntToStr(ExitCode));
        ShowRemoteResult(CustomMessage('RemoteResultFailedTitle'),
          FmtMessage(CustomMessage('RemoteDeployPreflightFailed'), [IntToStr(ExitCode)]), False);
        ShowingResult := True;
        Exit;
      end;
      if not RunRemoteDeploy(' -Observe ' + RemoteJob, ExitCode) then ExitCode := 3;

      case ExitCode of
        0: ShowRemoteResult(CustomMessage('RemoteResultReadyTitle'),
             CustomMessage('RemoteProgressReady'), True);
        2: ShowRemoteResult(CustomMessage('RemoteResultFailedTitle'),
             CustomMessage('RemoteProgressFailed'), False);
      else
        ShowRemoteResult(CustomMessage('RemoteResultPendingTitle'),
          CustomMessage('RemoteProgressTimedOut'), False);
      end;
    except
      Log(GetExceptionMessage);
      ShowRemoteResult(CustomMessage('RemoteResultFailedTitle'),
        CustomMessage('RemoteDeployFailed'), False);
    end;
    ShowingResult := True;
  finally
    if not ShowingResult then RemoteProgress.Hide;
  end;
end;

var
SelectedTasks: String;
Fullpassword: STring;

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
