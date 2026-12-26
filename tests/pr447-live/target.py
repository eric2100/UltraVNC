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
                subprocess.run(['target.exe',str(dest)],check=True,timeout=20)
                if gui.GetForegroundWindow()!=h: gui.SetForegroundWindow(h)
                if gui.GetForegroundWindow()!=h: raise RuntimeError('Explorer lost foreground')
                server=Path('lab-bin')/'winvnc.exe'
                result=subprocess.run([str(server),'-explorer-target'],capture_output=True,timeout=8,check=True)
                expected=(str(dest)+'\\').encode('utf-8')+b'\0'
                if not result.stdout.endswith(b'\0') or b'\0' in result.stdout[:-1] or result.stdout[:-1].decode('utf-8').casefold()!=expected[:-1].decode('utf-8').casefold(): raise RuntimeError('Unexpected WinVNC helper stdout')
                print('PASS actual WinVNC early-exit flag returned exact path')
                gui.PostMessage(h,win32con.WM_CLOSE,0,0)
                time.sleep(1)
                subprocess.run(['target.exe'],check=True,timeout=10)
                result=subprocess.run([str(server),'-explorer-target'],capture_output=True,timeout=8)
                if result.returncode==0 or result.stdout: raise RuntimeError('Invalid helper result without foreground Explorer')
                print('PASS actual WinVNC helper rejected unavailable target')
                raise SystemExit(0)
            finally:
                if gui.IsWindow(h): gui.PostMessage(h,win32con.WM_CLOSE,0,0)
    raise RuntimeError('Explorer unavailable on runner')
