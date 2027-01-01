import os, time, subprocess, sys
from pathlib import Path
from transfer import Session, windows, gui, wait, child
import psutil
case=sys.argv[1]
exe=Path(os.environ['VIEWER_EXE'])
assert len(os.environ['UVNC_REQUIRED_CERT_SHA256'])==64
if case=='pin': os.environ['UVNC_REQUIRED_CERT_SHA256']='0'*64
secret=os.environ.pop('LAB_OBSERVER_SECRET' if case=='observer' else 'LAB_SECRET')
if case=='wrong': secret='Z'+secret[1:]
extra=['-user','observer' if case=='observer' else 'operator']
if case=='legacy':
    del os.environ['UVNC_REQUIRED_CERT_SHA256']
    secret=os.environ['UVNC_TEST_PASSWORD']
    extra=['-prefervncauth']
class ViewerProcess:
    def __init__(self, process): self.process=process; self.pid=process.pid
    def poll(self): return None if self.process.is_running() else 1
    def terminate(self): self.process.terminate()
    def wait(self,timeout): return self.process.wait(timeout)


def launch_helper():
    existing=set(psutil.pids())
    env=os.environ.copy()
    # Remove inherited pin. The installed helper must supply the pin itself.
    pin=env.pop('UVNC_REQUIRED_CERT_SHA256')
    subprocess.run(['powershell.exe','-NoProfile','-ExecutionPolicy','Bypass','-File',str(exe.parent/'Start-SecureViewer.ps1'),'-Viewer',str(exe),'-Pin',pin,'-Endpoint','127.0.0.1::5900'],env=env,cwd=exe.parent,check=True,timeout=20)
    def locate():
        matches=[]
        for p in psutil.process_iter(['pid','name','exe']):
            if p.pid not in existing and (p.info['name'] or '').lower()=='vncviewer.exe' and (p.info['exe'] or '').lower()==str(exe).lower(): matches.append(p)
        if len(matches)>1: raise RuntimeError('Duplicate lab viewers')
        return matches[0] if matches else None
    return ViewerProcess(wait('installed secure Viewer helper did not start',locate,seconds=25))


v=launch_helper() if case=='observer' else subprocess.Popen([exe,'-nostatus','-autoacceptnodsm','-reconnectcounter','0','-autoreconnect','0',*extra,'-password',secret,'127.0.0.1::5900'],cwd=exe.parent)
try:
    if case=='observer':
        # Exercise actual native login UI rather than the command-line password path.
        dialog=wait('secure authentication dialog',lambda:next((h for h in windows(v.pid) if gui.IsWindowVisible(h) and gui.GetClassName(h)=='#32770' and child(h,604) and child(h,1006)),None),seconds=35)
        user_edit,pwd_edit=child(dialog,604),child(dialog,1006)
        assert len(secret)==128 and gui.SendMessage(pwd_edit,0x00D5,0,0)==128, 'Secure dialog does not permit full enrolled password'
        save=child(dialog,2083)
        assert save and not gui.IsWindowVisible(save) and not gui.IsWindowEnabled(save), 'Secure mode offered saved legacy password'
        gui.SendMessage(user_edit,0x000C,0,'observer')
        gui.SendMessage(pwd_edit,0x000C,0,secret)
        assert gui.SendMessage(pwd_edit,0x000E,0,0)==128, 'Password edit truncated input'
        gui.PostMessage(dialog,0x0111,1,0)
        print('PASS native pinned login dialog accepted 128 characters and disabled saved-password control')
    if case in ('valid','legacy','observer'):
        session=Session(v)
        session.desktop()
        session.check()
        session.done.set()
        print('PASS real Viewer authenticated desktop')
    else:
        denied=False
        for _ in range(150):
            time.sleep(.1)
            for h in windows(v.pid):
                if gui.IsWindowVisible(h):
                    assert gui.GetClassName(h)!='VNCMDI_Window'
                    if gui.GetClassName(h)=='#32770':
                        labels=[]
                        gui.EnumChildWindows(h,lambda w,l: labels.append(gui.GetWindowText(w)),None)
                        content=' '.join(labels).lower()
                        if case=='no-fallback' and 'requires vencrypt' in content:
                            denied=True
                        if ('pin mismatch' in content if case=='pin' else case=='wrong' and any(x in content for x in ['authentication failed','authentication rejected','認證失敗','驗證失敗','authentication failure'])):
                            denied=True
            if denied: break
        if not denied:
            print("No rejection dialog",case,v.poll(),[gui.GetClassName(h) for h in windows(v.pid)])
        assert denied,'Expected rejection dialog missing'
        print('PASS explicit rejection',case)
finally:
    if v.poll() is None: v.terminate()
    v.wait(timeout=10)
