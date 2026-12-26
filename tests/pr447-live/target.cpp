#include <windows.h>
#include <cstdio>
#include "../../winvnc/winvnc/ExplorerTarget.h"
int wmain(int argc, wchar_t** argv) {
    char out[MAX_PATH*3+1]{};
    bool ok = FilePaste::ForegroundDirectory(out,sizeof out);
    if(argc==1) {
        if(ok) return 3;
        puts("PASS no Explorer target");
        return 0;
    }
    if(!ok) return 1;
    wchar_t wide[MAX_PATH]{};
    if(!MultiByteToWideChar(CP_UTF8,MB_ERR_INVALID_CHARS,out,-1,wide,MAX_PATH) ||
        _wcsicmp(wide,(std::wstring(argv[1])+L"\\").c_str())) return 2;
    puts("PASS exact foreground Unicode Explorer path");
}
