import os, time, subprocess, sys
from pathlib import Path
from transfer import Session, windows, gui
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
v=subprocess.Popen([exe,'-nostatus','-autoacceptnodsm','-reconnectcounter','0','-autoreconnect','0',*extra,'-password',secret,'127.0.0.1::5900'],cwd=exe.parent)
try:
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
