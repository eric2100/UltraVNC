"""On a disposable GitHub Windows VM only: exercise Win32 clipboard and real RFB codec.
Append the native case to a temporary copy of the existing clipboard test target.
"""
import os
import subprocess
from pathlib import Path
if os.environ.get("RUNNER_ENVIRONMENT") != "github-hosted" or os.name != "nt":
    raise SystemExit("Requires an isolated GitHub Windows runner. Replaces clipboard.")
src = Path("vncviewer/ClientConnection.cpp").read_text(errors="replace")
methods = src[src.index("void ClientConnection::SendPastePacket"):src.index("// ProcessKeyEvent\n")]
fixture = r"""
struct omni_mutex_lock { explicit omni_mutex_lock(int) {} };
constexpr int XK_Control_L = 65507;
struct ClientConnection {
    HWND m_hwndcn, m_hwndMain;
    int m_clipMutex=0, ContentPasteTimer=1018, reconnectcounter=0;
    struct Options{bool m_ViewOnly=false, m_DisableClipboard=false;} opts, *m_opts=&opts;
    struct FT{DWORD ignoreSequence=0;bool m_fFileTransferRunning=false,m_fFileUploadRunning=false,m_fFileDownloadRunning=false;} ft,*m_pFileTransfer=&ft;
    static constexpr DWORD ContentPasteTimeoutMs=3000;
    DWORD m_initialClipboardSequence=0,m_pasteSequence=0,m_pasteStarted=0,m_remoteSequence=0,m_sentSequence=0;
    CARD32 m_pasteFormats=0;
    bool m_running=true;
    Clipboard m_clipboard{ClipboardSettings::defaultViewerCaps};
    std::string events;
    std::vector<BYTE> bytes;
    void WriteExactQueue(char*,int,int){}
    void WriteExact(char* p,int n){
        bytes.assign((BYTE*)p,(BYTE*)p+n);
        events+=n==4?'N':'P';
    }
    void SendKeyEvent(CARD32 k,bool d){events+=k==XK_Control_L?(d?'C':'c'):(d?'V':'v');}
    void FlushWriteQueue(bool,int){}
    void SendPastePacket(ExtendedClipboardDataMessage&);
    void CancelContentPaste();
    bool StartContentPaste();
    bool HandlePasteRequest(CARD32);
    bool IsContentPasteCurrent() const;
    void SendPasteKeystroke();
    void OnContentPasteTimeout();
};
"""
test = r"""
static void nativePaste(){
    HWND local=CreateWindowW(L"STATIC",L"source",WS_POPUP,0,0,40,40,NULL,NULL,NULL,NULL);
    HWND remote=CreateWindowW(L"STATIC",L"destination",WS_POPUP,0,0,40,40,NULL,NULL,NULL,NULL);
    CHECK(local && remote);
    SetFocus(remote);
    CHECK(GetFocus()==remote);
    ClientConnection c;
    c.m_hwndcn=c.m_hwndMain=remote;
    c.m_clipboard.settings.m_bSupportsEx=true;
    Clipboard peer(ClipboardSettings::defaultServerCaps);
    peer.settings.m_bSupportsEx=true;
    ExtendedClipboardDataMessage caps;
    peer.settings.PrepareCapsPacket(caps);
    receive(caps);
    CHECK(c.m_clipboard.settings.HandleCapsPacket(caps));
    for(CARD32 fmt: {CARD32(clipText),CARD32(clipDIB)}){
        const wchar_t label[]=L"\u7e41\u4e2d\r\n\U0001F600";
        BITMAPV5HEADER h={};
        h.bV5Size=sizeof(h);h.bV5Width=h.bV5Height=1;h.bV5Planes=1;h.bV5BitCount=32;
        h.bV5CSType=LCS_sRGB;h.bV5SizeImage=4;h.bV5Compression=BI_RGB;
        BYTE image[sizeof(h)+4]={};memcpy(image,&h,sizeof(h));image[sizeof(h)]=123;
        UINT id=fmt==clipText?CF_UNICODETEXT:CF_DIBV5;
        const BYTE* raw=fmt==clipText?(const BYTE*)label:image;
        size_t n=fmt==clipText?sizeof(label):sizeof(image);
        HGLOBAL block=GlobalAlloc(GMEM_MOVEABLE|GMEM_ZEROINIT,n);
        CHECK(block);
        memcpy(GlobalLock(block),raw,n);GlobalUnlock(block);
        CHECK(OpenClipboard(local));CHECK(EmptyClipboard());CHECK(SetClipboardData(id,block));CHECK(CloseClipboard());
        c.events.clear();
        CHECK(c.StartContentPaste() && c.events=="N");
        ExtendedClipboardDataMessage offer;
        memcpy(offer.GetBuffer(),c.bytes.data(),4);CHECK(offer.SetReceivedLength(4));
        CHECK(offer.GetFlags()==(clipNotify|fmt));
        peer.ResetTransferState();
        CARD32 request=peer.RequestFormats(offer.GetFlags()&clipFormatMask,false);
        CHECK(request==fmt);
        CHECK(c.HandlePasteRequest(clipRequest|request));
        CHECK(c.events=="NPCVvc");
        CHECK(!c.StartContentPaste());
        ExtendedClipboardDataMessage packet;
        packet.EnsureBufferLength((int)c.bytes.size(),false);
        memcpy(packet.GetBuffer(),c.bytes.data(),c.bytes.size());
        CHECK(packet.SetReceivedLength((int)c.bytes.size()));
        CHECK(OpenClipboard(local));CHECK(EmptyClipboard());CHECK(CloseClipboard());
        ClipboardData decoded;
        CHECK(decoded.Restore(remote,packet));
        CHECK(OpenClipboard(remote));
        HGLOBAL restored=(HGLOBAL)GetClipboardData(id);
        CHECK(restored && GlobalSize(restored)>=n);
        CHECK(!memcmp(GlobalLock(restored),raw,n));GlobalUnlock(restored);CHECK(CloseClipboard());
        CHECK(!c.StartContentPaste());
        printf("PASS Win32 native clipboard format %u, offer/request, byte equality and key order\n",id);
    }
    DestroyWindow(remote);DestroyWindow(local);
}
"""
p = Path("tests/clipboard.cpp")
original = p.read_bytes()
try:
    code = original.decode().replace("int main()", fixture + methods + test + "\nint main()").replace("testLegacy();","testLegacy();\n        nativePaste();")
    p.write_text(code,encoding="utf-8")
    subprocess.run(["msbuild","tests/clipboard.vcxproj","/p:Platform=x64","/p:Configuration=Release","/v:minimal"],check=True)
    subprocess.run(["build/clipboard-tests/clipboard.exe"],check=True)
finally:
    p.write_bytes(original)
