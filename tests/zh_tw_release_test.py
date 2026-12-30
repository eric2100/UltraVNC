"""Run before publishing the zh-TW fork from a clean Windows checkout."""
from pathlib import Path
import re, sys
root=Path(__file__).resolve().parents[1]
def read(name):
    return (root/name).read_text(encoding='utf-8-sig')
v=read('common/versionServerViewer.inc')
base='.'.join(re.search(r'#define\s+APS_'+x+r'NUMBER\s+(\d+)',v)[1] for x in ('MAJOR','MINOR','BUILD','MODIFICATION'))
suffix=re.search(r'#define\s+APS_VIEWER_VERSION_SUFFIX\s+"((?:-dev)?-[1-9]\d*)"',v)
assert suffix, 'Viewer custom revision suffix is missing'
full=base+suffix[1]
if len(sys.argv)>1: assert full==sys.argv[1]
d='installer/zh-tw/'
iss=read(d+'UltraVNC-ZhTW.iss')
label=full+' 非官方・流浪翰自製加強版'
asset='UltraVNC-'+full+'-x64-zh-TW-Enhanced-Setup'
assert 'OutputBaseFilename='+asset+'\n' in iss and asset+'.exe' in read(d+'Build.ps1')
result=iss[iss.index('procedure ShowRemoteResult'):iss.index('procedure InitializeWizard')]
assert re.search(r'if Succeeded then\s+begin\s+Log\([^\n]+\);\s+PostMessage\(RemoteResultButton.Handle, \$00F5, 0, 0\);',result)
assert iss.count('PostMessage(RemoteResultButton.Handle') == 1
actions=iss[iss.index('case ExitCode of'):iss.index('SelectedTasks: String')]
assert actions.count(', True);') == 1 and actions.count(', False);') == 3
assert re.search(r"0:\s*ShowRemoteResult\([^;]*'RemoteProgressReady'\), True\);",actions)
assert 'AppName=UltraVNC '+label in iss and '遠端更新部署' in iss
assert ("$installedTag = 'v"+full+"'") in read(d+'Update-Check.ps1')
remote=read(d+'Remote-Update.ps1')
assert '[Console]::OutputEncoding' not in remote, 'Setup can run without a console'
assert "[version]'"+base+"'" in remote and full in remote
for n in ('Changes-zh-TW','Changes','Info'):
    assert full in read(d+'text/'+n+'.txt'),n
for module in ('winvnc','vncviewer'):
    text=read('translations/'+module+'/ChineseTW/'+module+'.rc')
    assert label in text,module
    assert '<<<<<<<' not in text
    ids=re.findall(r'^\s+(IDS_\w+)\s+"',text,re.M)
    assert len(ids)==len(set(ids)), 'duplicate strings: '+str({x for x in ids if ids.count(x)>1})
for file,needle in [('vncviewer/ClientConnection.cpp','UpdateViewerCaption()'),('vncviewer/ClientConnection.cpp','WM_XBUTTONUP'),('vncviewer/ClientConnection.cpp','WM_DROPFILES'),('vncviewer/FileTransfer.cpp','UpdateQuickPanel()'),('vncviewer/FileTransfer.cpp','FileTransferControls::SelectedRows'),('winvnc/winvnc/RulesListView.cpp','IDS_RULE_ACTION'),('vncviewer/ClientConnectionTLS.cpp','IDS_CERT_INVALID'),('vncviewer/ClientConnection.cpp','ViewerText('),('winvnc/winvnc/vncmenu.cpp','ID_FORK_CHECK_UPDATE'),('winvnc/winvnc/vncclient.cpp','rfbEncodingExtendedMouseButtons'),('3rdparty/noVNC/core/rfb.js','ultraVncMonitorInfo')]:
    assert needle in read(file),(file,needle)
print('PASS release identity, update ceiling, UI markers, noVNC:',full)

