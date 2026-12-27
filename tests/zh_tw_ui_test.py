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


if __name__ == '__main__':
    check_language('vncviewer', 'vncviewer/res/resource.h',
                   r'IDS_PASTE_\w+|IDS_UPLOAD_\w+|IDS_VIEWER_\w+|IDS_H\d+|IDS_STRING50295|IDR_TRAY|IDC_OPTIONBUTTON|IDS_N7')
    check_language('winvnc', 'winvnc/winvnc/resource.h', r'IDS_(?:SETTINGS_)?RULE_\w+')
    # Exercise the selected-row iterator and history against native Win32 controls.
    with tempfile.TemporaryDirectory() as tmp:
        src=ROOT/'tests/file_transfer_controls_test.cpp'
        subprocess.run(['cl','/nologo','/EHsc','/std:c++17',str(src),'user32.lib','comctl32.lib'],cwd=tmp,check=True)
        subprocess.run([str(Path(tmp,'file_transfer_controls_test.exe'))],cwd=tmp,check=True)
