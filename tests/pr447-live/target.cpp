#define _WIN32_WINNT 0x0602
#include <windows.h>
#include <cstdio>
#include "../../winvnc/winvnc/ExplorerTarget.h"
int wmain(int argc, wchar_t** argv) {
    if (argc == 2 && wcscmp(argv[1], L"-explorer-target") == 0) {
        wchar_t fault[8] = {};
        if (GetEnvironmentVariableW(L"UVNC447_TEST_HANG", fault, 8)) Sleep(30000);
        return FilePaste::WriteForegroundDirectory();
    }
    char out[MAX_PATH*3+2]{};
    bool restored = false;
    bool ok = FilePaste::ResolveDirectory(nullptr, out, sizeof out, restored);
    if (!restored) return 4;
    if(argc==1) {
        if(ok) return 3;
        puts("PASS no Explorer target");
        return 0;
    }
    if(!ok) return 1;
    wchar_t wide[MAX_PATH]{};
    if(!MultiByteToWideChar(CP_UTF8,MB_ERR_INVALID_CHARS,out,-1,wide,MAX_PATH) ||
        _wcsicmp(wide,(std::wstring(argv[1])+L"\\").c_str())) return 2;
    puts("PASS bounded child returned exact foreground Unicode Explorer path");
    SetEnvironmentVariableW(L"UVNC447_TEST_HANG", L"1");
    ULONGLONG start = GetTickCount64();
    ok = FilePaste::ResolveDirectory(nullptr, out, sizeof out, restored);
    ULONGLONG elapsed = GetTickCount64() - start;
    SetEnvironmentVariableW(L"UVNC447_TEST_HANG", nullptr);
    if (ok || !restored || elapsed < 900 || elapsed > 10000) return 5;
    printf("PASS timed-out helper rejected in %llu ms\n", elapsed);
    return 0;
}
