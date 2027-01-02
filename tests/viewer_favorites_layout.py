"""Verify resource geometry and exercise the actual installed Viewer on Windows.
Only synthetic endpoints are used; no connection or credentials are required.
"""
from pathlib import Path
import re
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
FILES = ['vncviewer/res/vncviewer.rc',
         'translations/vncviewer/ChineseTW/vncviewer.rc']


class Layout(unittest.TestCase):
    def test_layout(self):
        # Combo resource height includes its popup; use a 16-DLU closed face.
        ids = ['IDC_LOGO', 'IDC_RADIODIRECT', 'IDC_RADIOREPEATER',
               'IDC_LINE1', 'IDC_HOSTNAME_EDIT', 'IDCONNECT', 'IDC_LINE2',
               'IDC_PROXY_EDIT', 'IDC_FAVORITES', 'IDC_FAVORITE_ADD',
               'IDC_FAVORITE_REMOVE', 'IDC_BUTTON_EXPAND', 'IDC_SHOWOPTIONS']
        for file in FILES:
            text = (ROOT / file).read_text(encoding='utf-8-sig')
            block = re.search(r'IDD_SESSION_DLG DIALOGEX.*?\nEND', text, re.S)[0]
            rects = []
            for identifier in ids:
                line = next(x for x in block.splitlines() if re.search(r'\b'+identifier+r'\b', x))
                x, y, w, h = map(int, re.search(r',(\d+),(\d+),(\d+),(\d+)(?:,|$)', line).groups())
                if identifier in ('IDC_HOSTNAME_EDIT', 'IDC_FAVORITES'):
                    h = 16
                self.assertGreaterEqual(x, 0)
                self.assertGreaterEqual(y, 0)
                self.assertLessEqual(x+w, 290)
                self.assertLessEqual(y+h, 113)
                for other, ox, oy, ow, oh in rects:
                    self.assertFalse(x < ox+ow and ox < x+w and y < oy+oh and oy < y+h,
                                     (file, identifier, other))
                rects.append((identifier, x, y, w, h))
            self.assertIn('IDC_TAB,"SysTabControl32",TCS_RAGGEDRIGHT | WS_TABSTOP,9,116,273,159', block)
            self.assertIn('IDC_DEFAULTBOX,"Static",SS_BLACKFRAME | SS_REALSIZEIMAGE,4,0,282,113', block)

    def test_persistence_is_separate(self):
        source = (ROOT / 'vncviewer/SessionDialog.cpp').read_text(encoding='utf-8-sig')
        self.assertIn(r'Software\\UltraVNC\\Viewer\\Favorites', source)
        self.assertIn('RegSetValueExW(key, name.c_str()', source)
        self.assertIn('RegDeleteValueW(key, selected.c_str()', source)
        apply = source[source.index('void ApplyFavorite('):source.index('} // namespace')]
        self.assertNotIn('connect(', apply)
        self.assertNotIn('LoadSettings', apply)
        self.assertNotIn('CreateFont(', source)


def live(exe):
    import ctypes as C
    from ctypes import wintypes as W
    import os
    import shutil
    import subprocess
    import tempfile
    import time
    import uuid
    import winreg

    user = C.WinDLL('user32', use_last_error=True)
    user.GetDlgItem.argtypes = [W.HWND, C.c_int]
    user.GetDlgItem.restype = W.HWND
    user.SendMessageW.argtypes = [W.HWND, W.UINT, W.WPARAM, W.LPARAM]
    user.SendMessageW.restype = C.c_ssize_t
    user.GetWindowRect.argtypes = [W.HWND, C.POINTER(W.RECT)]
    user.GetWindowRect.restype = W.BOOL
    user.IsWindowVisible.argtypes = [W.HWND]
    user.IsWindowVisible.restype = W.BOOL
    user.GetWindowThreadProcessId.argtypes = [W.HWND, C.POINTER(W.DWORD)]
    user.GetWindowThreadProcessId.restype = W.DWORD
    user.GetWindowTextW.argtypes = [W.HWND, W.LPWSTR, C.c_int]
    user.GetWindowTextW.restype = C.c_int
    user.GetDpiForWindow.argtypes = [W.HWND]
    user.GetDpiForWindow.restype = W.UINT
    CALLBACK = C.WINFUNCTYPE(W.BOOL, W.HWND, W.LPARAM)
    user.EnumWindows.argtypes = [CALLBACK, W.LPARAM]
    user.EnumWindows.restype = W.BOOL
    send = user.SendMessageW

    def child(hwnd, identifier):
        result = user.GetDlgItem(hwnd, identifier)
        assert result, identifier
        return result

    def find(proc):
        deadline = time.monotonic()+25
        while time.monotonic() < deadline:
            found = []
            @CALLBACK
            def callback(hwnd, _):
                pid = W.DWORD()
                user.GetWindowThreadProcessId(hwnd, C.byref(pid))
                if pid.value == proc.pid and user.IsWindowVisible(hwnd) and user.GetDlgItem(hwnd, 2086):
                    found.append(hwnd)
                return True
            user.EnumWindows(callback, 0)
            if found:
                return found[0]
            assert proc.poll() is None, 'Viewer exited'
            time.sleep(.25)
        raise AssertionError('Session dialog did not open')

    def rect(hwnd):
        bounds = W.RECT()
        assert user.GetWindowRect(hwnd, C.byref(bounds))
        return bounds.left, bounds.top, bounds.right, bounds.bottom

    def caption(hwnd):
        buf = C.create_unicode_buffer(512)
        user.GetWindowTextW(hwnd, buf, len(buf))
        return buf.value

    def set_text(hwnd, control, value):
        buf = C.create_unicode_buffer(value)
        send(child(hwnd, control), 0x000C, 0, C.addressof(buf))

    def get_text(hwnd, control):
        buf = C.create_unicode_buffer(1024)
        send(child(hwnd, control), 0x000D, len(buf), C.addressof(buf))
        return buf.value

    def command(hwnd, control, notification=0):
        send(hwnd, 0x0111, control | (notification << 16), child(hwnd, control))

    def items(hwnd):
        combo = child(hwnd, 2086)
        result = []
        for i in range(send(combo, 0x0146, 0, 0)):
            n = send(combo, 0x0149, i, 0)
            assert 0 <= n <= 513
            buf = C.create_unicode_buffer(n+1)
            send(combo, 0x0148, i, C.addressof(buf))
            result.append(buf.value)
        return result

    def choose(hwnd, name):
        combo = child(hwnd, 2086)
        send(combo, 0x014E, items(hwnd).index(name), 0)
        command(hwnd, 2086, 1)

    def mode(hwnd, repeater):
        for control, checked in [(1101, not repeater), (1172, repeater)]:
            send(child(hwnd, control), 0x00F1, int(checked), 0)
        command(hwnd, 1172 if repeater else 1101)

    def verify_geometry(hwnd, language):
        title = caption(hwnd)
        assert '1.8.4.8-dev-3' in title, title
        assert ('檢視器' in title) == (language == 'zhtw'), title
        mode(hwnd, True)
        ids = [2036, 1101, 1172, 2053, 1000, 2035, 2054, 1130,
               2086, 2087, 2088, 2048, 2032]
        bounds = []
        for identifier in ids:
            window = child(hwnd, identifier)
            assert user.IsWindowVisible(window), identifier
            x,y,r,b = rect(window)
            for other, ox,oy,orr,ob in bounds:
                assert not (x < orr and ox < r and y < ob and oy < b), (identifier,other)
            bounds.append((identifier,x,y,r,b))
        original = rect(hwnd)
        command(hwnd, 2048)
        expanded = rect(hwnd)
        assert expanded[3]-expanded[1] > original[3]-original[1], 'Expand failed'
        command(hwnd, 2048)
        assert rect(hwnd)[3]-rect(hwnd)[1] == original[3]-original[1], 'Collapse failed'
        print(f'PASS {language}: window layout at {user.GetDpiForWindow(hwnd)} DPI', flush=True)

    key_path = r'Software\UltraVNC\Viewer\Favorites'
    host = 'fav-'+uuid.uuid4().hex+'.example.invalid'
    repeat_id = 'ID:12345'
    proxy = host+'::5901'
    repeater = repeat_id+' | '+proxy
    proc = None
    try:
        with tempfile.TemporaryDirectory(prefix='uvnc-favorites-') as work:
            dest = Path(work)/'viewer'
            shutil.copytree(Path(exe).parent, dest)
            local = dest/Path(exe).name
            # Portable copy: disable the installed updater from this test executable.
            (dest/'Update-Check.ps1').unlink(missing_ok=True)
            for language in ['en', 'zhtw']:
                (dest/'options.vnc').write_text(f'[options]\r\nlanguage={language}\r\n', encoding='utf-16')
                proc = subprocess.Popen([str(local)], cwd=dest)
                hwnd = find(proc)
                verify_geometry(hwnd, language)
                if language == 'en':
                    mode(hwnd, False)
                    set_text(hwnd, 1000, host)
                    command(hwnd, 2087)
                    command(hwnd, 2087)
                    assert items(hwnd).count(host) == 1, 'Duplicate direct favorite'
                    mode(hwnd, True)
                    set_text(hwnd, 1000, repeat_id)
                    set_text(hwnd, 1130, proxy)
                    command(hwnd, 2087)
                    assert repeater in items(hwnd), 'Repeater favorite missing'
                else:
                    assert host in items(hwnd) and repeater in items(hwnd), 'Favorites not persisted'
                    choose(hwnd, repeater)
                    assert get_text(hwnd, 1000) == repeat_id and get_text(hwnd, 1130) == proxy
                    assert send(child(hwnd, 1172), 0x00F0, 0, 0) == 1
                    choose(hwnd, host)
                    assert get_text(hwnd, 1000) == host
                    assert send(child(hwnd, 1101), 0x00F0, 0, 0) == 1
                    command(hwnd, 2088)
                    assert host not in items(hwnd) and repeater in items(hwnd)
                    choose(hwnd, repeater)
                    command(hwnd, 2088)
                    assert repeater not in items(hwnd)
                proc.terminate()
                proc.wait(timeout=10)
                proc=None
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, key_path) as key:
                for name in [host,repeater]:
                    try:
                        winreg.QueryValueEx(key,name)
                    except FileNotFoundError:
                        continue
                    raise AssertionError('Removed favorite still in registry')
            print('PASS duplicate, direct/repeater selection, restart persistence and removal', flush=True)
    finally:
        if proc is not None and proc.poll() is None:
            proc.terminate()
            proc.wait(timeout=10)
        try:
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER,key_path,0,winreg.KEY_SET_VALUE) as key:
                for name in (host,repeater):
                    try: winreg.DeleteValue(key,name)
                    except FileNotFoundError: pass
        except FileNotFoundError:
            pass


if __name__ == '__main__':
    if len(sys.argv) == 3 and sys.argv[1] == '--viewer':
        live(Path(sys.argv[2]).resolve())
    else:
        unittest.main()
