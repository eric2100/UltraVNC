"""Run with x64 Python from an MSVC developer prompt after building both zh-TW DLLs."""
import ctypes
import re
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def check_language(module, header, pattern):
    folder = ROOT / 'translations' / module / 'ChineseTW'
    dll, = (folder / 'x64/Release').glob('*zhtw.dll')
    load = ctypes.windll.kernel32.LoadLibraryExW
    load.restype = ctypes.c_void_p
    handle = ctypes.c_void_p(load(str(dll), None, 2))  # LOAD_LIBRARY_AS_DATAFILE
    if not handle:
        raise ctypes.WinError()
    try:
        ids = dict(re.findall(r'#define\s+(\w+)\s+(\d+)', (ROOT / header).read_text(errors='replace')))
        rc = (folder / (module + '.rc')).read_text(encoding='utf-8-sig')
        keys = [key for key in ids if re.fullmatch(pattern, key)]
        assert keys
        for key in keys:
            match = re.search(r'^\s*' + key + r'\s+"([^"]+)"', rc, re.M)
            assert match, key
            expected = match[1].replace(r'\n', '\n').replace(r'\t', '\t')
            buf = ctypes.create_unicode_buffer(512)
            ctypes.windll.user32.LoadStringW(handle, int(ids[key]), buf, len(buf))
            assert buf.value == expected, (key, buf.value, expected)
        print(module, len(keys), 'strings checked')
    finally:
        ctypes.windll.kernel32.FreeLibrary(handle)


def check_selection():
    source = (ROOT / 'vncviewer/FileTransfer.cpp').read_text(encoding='utf-8-sig')
    with tempfile.TemporaryDirectory() as tmp:
        for side in ('Local', 'Remote'):
            name = 'hWnd' + side + 'List'
            start = source.index('const bool allSelected = ListView_GetSelectedCount(' + name)
            loop = source[start:source.index('{', start)]
            code = r"""
#include <windows.h>
#include <commctrl.h>
#include <cassert>
#include <vector>
int main() {
    InitCommonControls();
    HWND list = CreateWindowW(WC_LISTVIEWW, L"", WS_POPUP | LVS_REPORT | LVS_OWNERDATA,
        0, 0, 400, 300, nullptr, nullptr, GetModuleHandle(nullptr), nullptr);
    assert(list);
    for (int nCount : {0, 1, 10000}) {
        ListView_SetItemCount(list, nCount);
        for (int stride : {0, 1000, 3, 1}) {
            ListView_SetItemState(list, -1, 0, LVIS_SELECTED);
            if (stride)
                for (int i = nCount - 1; i >= 0; i -= stride)
                    ListView_SetItemState(list, i, LVIS_SELECTED, LVIS_SELECTED);
            std::vector<int> expected, actual;
            for (int i = 0; i < nCount; ++i)
                if (ListView_GetItemState(list, i, LVIS_SELECTED) & LVIS_SELECTED)
                    expected.push_back(i);
            int nSelected = -1;
            LOOP { actual.push_back(nSelected); }
            assert(expected == actual);
            assert(actual.size() == (stride ? (nCount + stride - 1) / stride : 0));
        }
    }
    DestroyWindow(list);
}
""".replace('LOOP', loop.replace(name, 'list'))
            Path(tmp, 'selection.cpp').write_text(code, encoding='ascii')
            subprocess.run(['cl', '/nologo', '/EHsc', 'selection.cpp', 'user32.lib', 'comctl32.lib'],
                           cwd=tmp, check=True)
            subprocess.run([str(Path(tmp, 'selection.exe'))], cwd=tmp, check=True)
            print(side, 'selection order checked')


if __name__ == '__main__':
    check_language('vncviewer', 'vncviewer/res/resource.h',
                   r'IDS_PASTE_\w+|IDS_UPLOAD_\w+|IDS_VIEWER_\w+|IDS_H\d+|IDS_STRING50295|IDR_TRAY|IDC_OPTIONBUTTON|IDS_N7')
    check_language('winvnc', 'winvnc/winvnc/resource.h', r'IDS_(?:SETTINGS_)?RULE_\w+')
    check_selection()
