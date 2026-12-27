from pathlib import Path
import re, subprocess, sys, tempfile
root=Path(sys.argv[1]).resolve()
n=sys.argv[2]
with tempfile.TemporaryDirectory() as temp:
    d=Path(temp)
    if n=='450':
        folder=root/'winvnc/winvnc'
        zh=root/'translations/winvnc/ChineseTW/winvnc.rc'
        en=folder/'winvnc.rc'
        keys=['IDS_RULE_ACTION','IDS_RULE_COLUMN','IDS_RULE_MISSING','IDS_RULE_INVALID','IDS_RULE_ADD','IDS_SETTINGS_RULE_ACCEPT','IDS_SETTINGS_RULE_QUERY','IDS_SETTINGS_RULE_REJECT','IDS_TRAY_RESTART_SERVER','IDS_TRAY_SHUTDOWN_SERVER']
        code=(folder/'RulesListView.cpp').read_text(encoding='utf-8-sig')
        functions=code[code.index('namespace {'):code.index('RulesListView::RulesListView()')]
        menu=(folder/'vncmenu.cpp').read_text(encoding='utf-8-sig')
        assert 'settings->getAllowShutdown() ? MF_ENABLED : MF_GRAYED' in menu
        assert 'SetMenuItemInfoW(m_hmenu, ID_CLOSE, FALSE, &item)' in menu
        source=r'''
#include <windows.h>
#include <commctrl.h>
#include <cassert>
#include "resource.h"
HINSTANCE hInstResDLL;
FUNCTIONS
int main() {
    auto zh=LoadLibraryExW(L".\\zh.dll",nullptr,LOAD_LIBRARY_AS_DATAFILE);
    auto legacy=LoadLibraryExW(L".\\legacy.dll",nullptr,LOAD_LIBRARY_AS_DATAFILE);
    assert(zh&&legacy);
    InitCommonControls();
    auto parent=CreateWindowW(L"STATIC",L"",WS_POPUP,0,0,300,200,nullptr,nullptr,nullptr,nullptr);
    auto list=CreateWindowW(WC_LISTVIEWW,L"",WS_CHILD|LVS_REPORT,0,0,300,200,parent,nullptr,nullptr,nullptr);
    assert(parent&&list);
    LVCOLUMNW col{}; col.mask=LVCF_TEXT|LVCF_WIDTH; col.pszText=(wchar_t*)L"Action"; col.cx=100;
    SendMessageW(list,LVM_INSERTCOLUMNW,0,(LPARAM)&col);
    wchar_t s[128];
    hInstResDLL=zh;
    ShowAction(list,0,'+',true); ShowAction(list,1,'?',true); ShowAction(list,2,'-',true);
    LVITEMW row{};row.mask=LVIF_TEXT;row.pszText=s;row.cchTextMax=128;
    for(int i=0;i<3;i++){
      row.iItem=i;
      assert(SendMessageW(list,LVM_GETITEMW,0,(LPARAM)&row));
      assert(std::wstring(s)==(i==0?L"接受":i==1?L"詢問":L"拒絕"));
    }
    hInstResDLL=legacy; ShowAction(list,0,'-',false);
    row.iItem=0; assert(SendMessageW(list,LVM_GETITEMW,0,(LPARAM)&row));
    assert(std::wstring(s)==L"Refuse");
    RuleText(IDS_RULE_ACTION,L"Action",s); assert(std::wstring(s)==L"Action");
    hInstResDLL=zh; RuleText(IDS_RULE_ACTION,L"Action",s); assert(std::wstring(s)==L"動作");
    FreeLibrary(legacy);FreeLibrary(zh);DestroyWindow(parent);
}
'''.replace('FUNCTIONS',functions).replace('#include <cassert>','#include <cassert>\n#include <string>')
    elif n=='453':
        folder=root/'vncviewer/res'
        zh=root/'translations/vncviewer/ChineseTW/vncviewer.rc'
        en=folder/'vncviewer.rc'
        keys=['IDS_L88']+['IDS_CERT_'+x for x in ('INVALID','VIEW','REMEMBER','CONTINUE','UNTRUSTED_ROOT','NAME_MISMATCH','EXPIRED','UNKNOWN_ERROR')]
        code=(root/'vncviewer/ClientConnectionTLS.cpp').read_text(encoding='utf-8-sig')
        function=code[code.index('bool SetLastError(char *error'):code.index('\n};',code.index('bool SetLastError(char *error'))]
        reason=code[code.index('std::wstring reason;'):code.index('const auto title = ViewerText(IDS_L88);')]
        assert code.count('HRESULT_FROM_WIN32(GetLastError())')>=2
        source=r'''
#include <windows.h>
#include <wincrypt.h>
#include <cassert>
#include <cstdio>
#include <string>
#include "ViewerText.h"
#include "res/resource.h"
HINSTANCE m_hInstResDLL;
struct Session {
 char lastError[1024]{};
 wchar_t lastErrorWide[1024]{};
 HRESULT lastErrorCode=S_OK;
 FUNCTION
};
std::wstring warning(Session& session) {
 REASON
 return message;
}
int main() {
 auto zh=LoadLibraryExW(L".\\zh.dll",nullptr,LOAD_LIBRARY_AS_DATAFILE);
 auto legacy=LoadLibraryExW(L".\\legacy.dll",nullptr,LOAD_LIBRARY_AS_DATAFILE);
 assert(zh&&legacy);
 for(auto dll:{zh,legacy}) {
   m_hInstResDLL=dll;
   const HRESULT codes[]={CERT_E_UNTRUSTEDROOT,CERT_E_CN_NO_MATCH,CERT_E_EXPIRED,(HRESULT)0x81234567,HRESULT_FROM_WIN32(ERROR_ACCESS_DENIED)};
   for(auto hr:codes) {
     Session session;
     assert(!session.SetLastError(nullptr,hr)); assert(session.lastErrorCode==hr);
     wchar_t hex[16]; swprintf_s(hex,L"0x%08X",(unsigned)hr);
     const auto w=warning(session);
     assert(w.find(hex)!=std::wstring::npos && w.find(ViewerText(IDS_CERT_CONTINUE))!=std::wstring::npos);
     if(hr==CERT_E_UNTRUSTEDROOT) assert(w.find(ViewerText(IDS_CERT_UNTRUSTED_ROOT))!=std::wstring::npos);
     if(hr==CERT_E_CN_NO_MATCH) assert(w.find(ViewerText(IDS_CERT_NAME_MISMATCH))!=std::wstring::npos);
     if(hr==CERT_E_EXPIRED) assert(w.find(ViewerText(IDS_CERT_EXPIRED))!=std::wstring::npos);
   }
   assert(ViewerText(IDS_CERT_INVALID)==(dll==zh?L"無法驗證伺服器憑證":L"Invalid server certificate"));
 }
 FreeLibrary(legacy);FreeLibrary(zh);
}
'''.replace('FUNCTION',function).replace('REASON',reason)
    else:raise ValueError(n)
    def strings(p):
        return dict(re.findall(r'^\s*(IDS_\w+)\s+"([^"]+)"',p.read_text(encoding='utf-8-sig'),re.M))
    def rc_file(p,values):
        hdr=folder/'resource.h'
        p.write_text('#pragma code_page(65001)\n#include "resource.h"\nSTRINGTABLE\nBEGIN\n'+'\n'.join('  '+key+' "'+values[key]+'"' for key in keys if key in values)+'\nEND\n',encoding='utf-8')
    zhs,ens=strings(zh),strings(en)
    assert all(zhs.get(k) for k in keys)
    if n=='453': assert all(ens.get(k) for k in keys)
    if n=='450': assert all(ens.get(k) for k in keys if k.startswith('IDS_TRAY_'))
    rc_file(d/'zh.rc',zhs);rc_file(d/'en.rc',ens)
    (d/'legacy.rc').write_text('STRINGTABLE\nBEGIN\n 42 "legacy"\nEND\n')
    for language in ['zh','en','legacy']:
        subprocess.run(['rc','/nologo','/i',str(folder),'/fo',language+'.res',language+'.rc'],cwd=d,check=True)
        if language!='en':
            subprocess.run(['link','/nologo','/dll','/noentry','/machine:x64','/out:'+language+'.dll',language+'.res'],cwd=d,check=True)
    (d/'test.cpp').write_text(source,encoding='utf-8')
    includes=[str(folder),str(root/'vncviewer')]
    subprocess.run(['cl','/nologo','/std:c++17','/utf-8','/EHsc',*['/I'+p for p in includes],'test.cpp','en.res','user32.lib','comctl32.lib'],cwd=d,check=True)
    subprocess.run([str(d/'test.exe')],cwd=d,check=True,timeout=20)
    print('PASS PR',n,'native extracted language/English fallback and '+('Win32 rules list' if n=='450' else 'HRESULT and known/unknown TLS warning preservation'))
