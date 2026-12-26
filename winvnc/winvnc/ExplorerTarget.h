// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include <exdisp.h>
#include <shlwapi.h>
#include <string>
#pragma comment(lib, "oleaut32.lib")
#pragma comment(lib, "shlwapi.lib")

namespace FilePaste {
template<class T> struct Interface {
    T* ptr = nullptr;
    ~Interface() { if (ptr) ptr->Release(); }
};

// Only use a single unambiguous Explorer window. Shell namespaces, multiple
// matching tabs, UNC paths and inaccessible desktops require manual selection.
inline bool ForegroundDirectory(char* output, int capacity)
{
    HWND active = GetForegroundWindow();
    wchar_t cls[64] = {};
    if (!active || !GetClassNameW(active, cls, 64) ||
        (wcscmp(cls, L"CabinetWClass") && wcscmp(cls, L"ExploreWClass"))) return false;
    HRESULT init = CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    if (FAILED(init) && init != RPC_E_CHANGED_MODE) return false;
    struct Apartment { bool release; ~Apartment() { if (release) CoUninitialize(); } } apt{SUCCEEDED(init)};
    Interface<IShellWindows> windows;
    if (FAILED(CoCreateInstance(__uuidof(ShellWindows), nullptr, CLSCTX_LOCAL_SERVER,
                                IID_PPV_ARGS(&windows.ptr)))) return false;
    long count = 0;
    if (FAILED(windows.ptr->get_Count(&count)) || count > 128) return false;
    std::wstring found;
    for (long i = 0; i < count; ++i) {
        VARIANT index = {};
        index.vt = VT_I4;
        index.lVal = i;
        Interface<IDispatch> dispatch;
        Interface<IWebBrowser2> browser;
        SHANDLE_PTR handle = 0;
        if (windows.ptr->Item(index, &dispatch.ptr) != S_OK || !dispatch.ptr ||
            FAILED(dispatch.ptr->QueryInterface(IID_PPV_ARGS(&browser.ptr))) ||
            FAILED(browser.ptr->get_HWND(&handle)) || reinterpret_cast<HWND>(handle) != active)
            continue;
        if (!found.empty()) return false;
        BSTR url = nullptr;
        HRESULT hr = browser.ptr->get_LocationURL(&url);
        wchar_t path[MAX_PATH] = {};
        DWORD len = MAX_PATH;
        bool ok = SUCCEEDED(hr) && url && !_wcsnicmp(url, L"file:///", 8) &&
            SUCCEEDED(PathCreateFromUrlW(url, path, &len, 0));
        SysFreeString(url);
        if (!ok || !iswalpha(path[0]) || path[1] != L':' || path[2] != L'\\' ||
            wcslen(path) >= MAX_PATH - 3) return false;
        wchar_t root[] = {path[0], L':', L'\\', 0};
        if (GetDriveTypeW(root) != DRIVE_FIXED) return false;
        found = path;
        if (found.back() != L'\\') found += L'\\';
    }
    return !found.empty() && GetForegroundWindow() == active &&
        WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, found.c_str(), -1, output, capacity, nullptr, nullptr) > 0;
}
}
