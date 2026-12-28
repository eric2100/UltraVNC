"""Exercise production compact-upload timer dispatch in a real Win32 modal loop."""
import subprocess
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
src = (root / 'vncviewer/FileTransfer.cpp').read_text('utf8')

def block(start, end):
    a = src.index(start)
    return src[a:src.index(end, a)]

code = r'''
#include <windows.h>
#include <commctrl.h>
#include <cassert>
#include <atomic>
#include <cstdio>
#include <cstdlib>
#include "ClipboardFiles.h"
#define IDC_PROGRESS 12
#define IDC_LOCAL_FILELIST 13
#define IDC_REMOTE_FILELIST 14
void FTListViewClear(HWND) {}
#define IDS_QUICK_DETAILS 50495
HINSTANCE m_hInstResDLL=GetModuleHandle(nullptr);
static void check(bool ok, const char* message) {
    if (!ok) { std::fprintf(stderr, "FAIL: %s\n", message); std::exit(42); }
}
struct Client {
    HWND m_hwndMain=nullptr;
    int keepalives=0;
    void SendKeepAlive(bool a, bool b) {
        assert(!a && b);
        ++keepalives;
    }
};
struct FileTransfer {
    Client client;
    Client* m_pCC=&client;
    HWND hWnd=nullptr;
    bool m_fVisible=true, m_fFileCommandPending=false;
    int m_nFilesToTransfer=0,m_nFilesTransfered=0;
    int permissions=0, ticks=0, phase=0, previousTicks=0;
    UINT_PTR m_timer=0;
    DWORD fixtureStart=0;
    FilePaste::Selection directPaste;
    void RequestPermission() {
        check(m_fFileCommandPending, "Legacy permission timer did not set pending");
        ++permissions;
    }
    void ShowFileTransferWindow(bool visible) { ShowWindow(hWnd, SW_SHOW); m_fVisible=visible; }
    MEMBERS
};
DEFS
// The entire production WM_TIMER case is included alongside the quick panel handlers.
// No fake QuickTick handler or direct UpdateQuickPanel call is in the fixture.
static INT_PTR productionDispatch(HWND hWnd, UINT uMsg, WPARAM wParam, LPARAM lParam, FileTransfer* _this) {
    switch (uMsg) {
        HANDLERS
    }
    return FALSE;
}
static int pass=0;
static constexpr UINT_PTR FixtureTick=55;
static INT_PTR CALLBACK proc(HWND hWnd, UINT uMsg, WPARAM wParam, LPARAM lParam) {
    auto _this=reinterpret_cast<FileTransfer*>(GetWindowLongPtr(hWnd,DWLP_USER));
    if (uMsg==WM_INITDIALOG) {
        _this=(FileTransfer*)lParam;
        SetWindowLongPtr(hWnd,DWLP_USER,lParam);
        _this->hWnd=hWnd;
        CreateWindowW(PROGRESS_CLASSW,L"",WS_CHILD,0,0,100,20,hWnd,(HMENU)IDC_PROGRESS,nullptr,nullptr);
        _this->BeginQuickTransfer();
        assert(_this->quickPanel);
        _this->fixtureStart=GetTickCount();
        check(SetTimer(hWnd,FixtureTick,25,nullptr)!=0,"Fixture timer");
        return TRUE;
    }
    // Only the test's unique scheduling timer is intercepted; QuickTick, the
    // legacy request timer and the keepalive timer reach productionDispatch.
    if (uMsg==WM_TIMER && wParam==FixtureTick && _this) {
        auto& f=*_this;
        check(GetTickCount()-f.fixtureStart<5000,"Timed out waiting for real timer dispatch");
        if (f.phase==0) {
            check(!IsWindowVisible(hWnd)&&IsWindowVisible(f.quickPanel),"Compact panel must be visible");
            f.m_nFilesToTransfer=4;
            f.m_nFilesTransfered=2;
            f.quickFile=2;
            f.waitingForTarget=false;
            SendDlgItemMessage(hWnd,IDC_PROGRESS,PBM_SETPOS,47,0);
            f.previousTicks=f.ticks;
            f.phase=1;
        } else if (f.phase==1 && f.ticks>f.previousTicks) {
            check(f.permissions==0&&!f.m_fFileCommandPending,"QuickTick requested permission");
            check(f.client.keepalives==0,"QuickTick invoked keepalive");
            check(SendDlgItemMessage(f.quickPanel,1,PBM_GETPOS,0,0)==47,"Real QuickTick did not update progress");
            check(productionDispatch(hWnd,WM_TIMER,QuickTick,0,nullptr)==TRUE,"QuickTick with no dialog data");
            f.m_timer=SetTimer(hWnd,3333,40,nullptr);
            check(f.m_timer!=0&&SetTimer(hWnd,100,40,nullptr)!=0,"Legacy timers");
            SendDlgItemMessage(hWnd,IDC_PROGRESS,PBM_SETPOS,61,0);
            f.previousTicks=f.ticks;
            f.phase=2;
        } else if (f.phase==2 && f.ticks>f.previousTicks && f.client.keepalives>0) {
            check(f.permissions==1&&f.m_timer==0&&f.m_fFileCommandPending,"Legacy permission timer was not dispatched exactly once");
            check(SendDlgItemMessage(f.quickPanel,1,PBM_GETPOS,0,0)==61,"Progress stopped after legacy timers");
            KillTimer(hWnd,100);
            f.previousTicks=f.ticks;
            if (pass==0) PostMessage(hWnd,QuickDone,0,0);
            else if (pass==1) SendMessage(f.quickPanel,WM_LBUTTONUP,0,0);
            else if (pass==2) {
                f.waitingForTarget=true;
                f.quickStart=GetTickCount()-21000;
            } else {
                f.quickRefresh=true;
                f.quickRefreshStart=GetTickCount()-21000;
            }
            f.phase=3;
        } else if (f.phase==3 && !f.quickPanel) {
            check(pass!=0,"Completion did not close the modal dialog");
            check(IsWindowVisible(hWnd)&&!f.quickActive,"Fallback did not restore full dialog");
            check(f.permissions==1,"Fallback caused an extra permission request");
            if (pass>=2) check(f.ticks>f.previousTicks,"Timeout did not run through real QuickTick");
            // Both fallback and completion should stop future quick timer ticks.
            f.previousTicks=f.ticks;
            f.phase=4;
            f.fixtureStart=GetTickCount();
        } else if (f.phase==4 && GetTickCount()-f.fixtureStart>=400) {
            check(f.ticks==f.previousTicks,"QuickTick survived panel closure");
            check(f.permissions==1,"Closed panel caused an extra permission request");
            KillTimer(hWnd,FixtureTick);
            EndDialog(hWnd,1);
        }
        return TRUE;
    }
    if (uMsg==WM_TIMER && wParam==QuickTick && _this) ++_this->ticks;
    if (uMsg==WM_COMMAND && wParam==IDCANCEL && _this) {
        check(pass==0&&!_this->quickPanel&&!_this->quickActive,"Completion did not stop the panel");
        check(_this->permissions==1,"Completion caused an extra permission request");
        KillTimer(hWnd,FixtureTick);
        EndDialog(hWnd,1);
        return TRUE;
    }
    return productionDispatch(hWnd,uMsg,wParam,lParam,_this);
}
int main() {
    InitCommonControls();
    struct { DLGTEMPLATE d; WORD menu,cls,title; } dlg={};
    dlg.d.style=WS_POPUP|WS_CAPTION|DS_CENTER|DS_SETFOREGROUND;
    dlg.d.cx=100; dlg.d.cy=80;
    for(pass=0;pass<4;pass++) {
        FileTransfer ft;
        check(DialogBoxIndirectParamW(m_hInstResDLL,&dlg.d,nullptr,proc,(LPARAM)&ft)==1,"Modal dialog failed");
    }
}
'''
h = (root / 'vncviewer/FileTransfer.h').read_text('utf8')
code = code.replace('MEMBERS', h[h.index('HWND quickPanel'):h.index('bool CanPasteDirectly')])
code = code.replace('DEFS', block('namespace {\nconstexpr UINT QuickDetails', 'void FileTransfer::ShowFileTransferWindow') + block('void FileTransfer::BeginQuickTransfer()', 'int FileTransfer::DoDialog()'))
code = code.replace('HANDLERS', block('case WM_WINDOWPOSCHANGING:', 'case WM_INITDIALOG:'))

with tempfile.TemporaryDirectory() as d:
    Path(d, 'quick.cpp').write_text(code, encoding='utf8')
    subprocess.run(['cl', '/nologo', '/EHsc', '/std:c++17', '/utf-8', '/I' + str(root/'vncviewer'), 'quick.cpp',
                    'comctl32.lib', 'user32.lib', 'gdi32.lib'], cwd=d, check=True)
    subprocess.run([str(Path(d, 'quick.exe'))], cwd=d, check=True, timeout=20)
print('PASS real QuickTick dispatch, live progress, legacy timers, completion, click and both timeout fallbacks')
