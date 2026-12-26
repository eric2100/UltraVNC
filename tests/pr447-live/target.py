import subprocess, tempfile, os, time
import win32gui as gui, win32com.client, win32con
from pathlib import Path
with tempfile.TemporaryDirectory(dir=os.environ['RUNNER_TEMP']) as d:
    dest=Path(d)/'Paste 測試 447'
    dest.mkdir()
    shell=win32com.client.Dispatch('Shell.Application')
    subprocess.Popen(['explorer.exe',str(dest)])
    for i in range(45):
        time.sleep(1)
        for win in shell.Windows():
            try:
                if Path(win.Document.Folder.Self.Path) != dest: continue
                h=win.HWND
            except Exception: continue
            if gui.GetForegroundWindow()!=h:
                try: gui.SetForegroundWindow(h)
                except Exception: continue
            if gui.GetForegroundWindow()!=h: continue
            try:
                subprocess.run(['target.exe',str(dest)],check=True)
                gui.PostMessage(h,win32con.WM_CLOSE,0,0)
                time.sleep(1)
                subprocess.run(['target.exe'],check=True)
                raise SystemExit(0)
            finally:
                if gui.IsWindow(h): gui.PostMessage(h,win32con.WM_CLOSE,0,0)
    raise RuntimeError('Explorer unavailable on runner')
