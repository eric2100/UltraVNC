"""Server-side role assertions for the disposable paired Windows test only.
Raw RFB bypasses Viewer-side read-only restrictions; the actual Viewer login
is covered independently in login.py. Operator is the positive control.
"""
import hashlib
import json
import os
from pathlib import Path
import socket
import ssl
import struct
import sys
import time
import zlib

if os.environ.get('RUNNER_ENVIRONMENT')!='github-hosted' or os.environ.get('GITHUB_REPOSITORY')!='eric2100/UltraVNC' or os.environ.get('RUNNER_OS')!='Windows' or os.environ.get('GITHUB_ACTIONS')!='true':
    raise SystemExit('Disposable fork Windows runner only')
ROOT=Path(os.environ['RUNNER_TEMP'])
READY=ROOT/'uvnc-role-ready.json'
EVENTS=ROOT/'uvnc-role-events.txt'
SENTINEL='uvnc-role-clipboard-before'
MARKER='uvnc-role-clipboard-write'
EXT_MARKER='uvnc-role-clipboard-extended-繁中'
FILE_ROOT=Path(r'C:\UV47Data')


def clipboard(value=None):
    import win32clipboard as wc
    for _ in range(80):
        try:
            wc.OpenClipboard()
            break
        except Exception:
            time.sleep(.05)
    else: raise RuntimeError('Cannot access lab clipboard')
    try:
        if value is not None:
            wc.EmptyClipboard()
            wc.SetClipboardText(value,wc.CF_UNICODETEXT)
        else:
            return wc.GetClipboardData(wc.CF_UNICODETEXT)
    finally:
        wc.CloseClipboard()


def fixture():
    import win32api, win32con as c, win32gui as g
    def onmessage(h,m,w,l):
        if m == c.WM_CHAR and w == ord('x'):
            with EVENTS.open('a',encoding='ascii') as f: f.write('key\n')
        elif m == c.WM_LBUTTONDOWN:
            with EVENTS.open('a',encoding='ascii') as f: f.write('mouse\n')
        elif m==c.WM_DESTROY:
            g.PostQuitMessage(0)
            return 0
        return g.DefWindowProc(h,m,w,l)
    wc=g.WNDCLASS(); wc.hInstance=win32api.GetModuleHandle(None)
    wc.lpszClassName='UVNCObserverRoleFixture'; wc.lpfnWndProc=onmessage
    wc.hbrBackground=c.COLOR_WINDOW+1
    g.RegisterClass(wc)
    h=g.CreateWindowEx(c.WS_EX_TOPMOST,wc.lpszClassName,'Disposable UltraVNC role fixture',c.WS_OVERLAPPEDWINDOW|c.WS_VISIBLE,20,20,340,240,0,0,wc.hInstance,None)
    g.ShowWindow(h,c.SW_SHOWNORMAL)
    g.UpdateWindow(h)
    x,y=g.ClientToScreen(h,(80,80))
    # Request screen pixels in the same region as the input target.
    READY.write_text(json.dumps({'x':x,'y':y}),encoding='ascii')
    print('PASS isolated fixture visible',x,y,flush=True)
    g.PumpMessages()


def reset():
    EVENTS.write_text('',encoding='ascii')
    clipboard(SENTINEL)
    assert clipboard()==SENTINEL


def verify(role):
    # Positive operator checks must prove actual input/clipboard delivery;
    # otherwise an observer negative result would be vacuous.
    limit=time.monotonic()+10 if role=='operator' else time.monotonic()+2
    while True:
        events=EVENTS.read_text(encoding='ascii').splitlines()
        data=clipboard()
        if role=='operator' and all(x in events for x in ('key','mouse')) and data==EXT_MARKER: break
        if role=='observer' and (events or data!=SENTINEL): raise AssertionError('Observer changed desktop or clipboard')
        if time.monotonic()>=limit:
            if role=='operator': raise AssertionError('Operator positive control missing: '+repr(events)+' clipboard_match='+str(data==EXT_MARKER))
            break
        time.sleep(.2)
    created=(FILE_ROOT/('argon-role-'+role)).is_dir()
    assert created == (role=='operator'), 'Unexpected file-system mutation for '+role
    print('PASS server-side '+role+' keyboard, mouse, extended clipboard and directory-create assertions',flush=True)


def exact(sock,n):
    out=bytearray()
    while len(out)<n:
        part=sock.recv(n-len(out))
        if not part: raise EOFError('RFB closed early')
        out.extend(part)
    return bytes(out)


def frame(sock, bpp, x, y):
    sock.sendall(struct.pack('>BBHHHH',3,0,x,y,120,80))
    while True:
        kind=exact(sock,1)[0]
        if kind==0:
            _,count=struct.unpack('>BH',exact(sock,3))
            total=0
            for _ in range(count):
                _,_,w,h,encoding=struct.unpack('>HHHHi',exact(sock,12))
                assert encoding==0 and 0<w<=16384 and 0<h<=16384, (w,h,encoding)
                size=w*h*bpp
                exact(sock,size)
                total+=size
            if total:
                assert total>=4096, total
                return total
        elif kind==2: continue
        elif kind==3:
            size=struct.unpack('>i',exact(sock,7)[3:])[0]
            assert 0<=abs(size)<=1048576
            exact(sock,abs(size))
        elif kind==7:
            subtype,param,size,length=struct.unpack('>BHII',exact(sock,11))
            assert subtype==11 and size==0xffffffff and length<=4096, 'Unexpected file command response'
            exact(sock,length)
        else: raise AssertionError('Unexpected RFB message while reading framebuffer: '+str(kind))


def raw(role):
    user=role.encode('ascii')
    pwd=os.environ['LAB_OBSERVER_SECRET' if role=='observer' else 'LAB_SECRET'].encode('ascii')
    pin=os.environ['UVNC_REQUIRED_CERT_SHA256'].lower()
    conn=socket.create_connection(('127.0.0.1',5900),timeout=30)
    with conn:
        assert exact(conn,12).startswith(b'RFB ')
        conn.sendall(b'RFB 003.008\n')
        assert exact(conn,2)==bytes((1,19))
        conn.sendall(bytes((19,)))
        assert exact(conn,2)==b'\x00\x02'
        conn.sendall(b'\x00\x02')
        assert exact(conn,1)==b'\x00'
        assert exact(conn,5)==struct.pack('>BI',1,262)
        conn.sendall(struct.pack('>I',262))
        assert exact(conn,1)==b'\x01'
        ctx=ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
        ctx.check_hostname=False
        ctx.verify_mode=ssl.CERT_NONE  # Explicit DER pin verification before any credentials.
        ctx.minimum_version=ssl.TLSVersion.TLSv1_2
        with ctx.wrap_socket(conn,server_hostname='localhost') as s:
            assert hashlib.sha256(s.getpeercert(binary_form=True)).hexdigest()==pin
            s.sendall(struct.pack('>II',len(user),len(pwd))+user+pwd)
            assert exact(s,4)==b'\x00'*4, 'Secure authentication rejected'
            s.sendall(b'\x01')
            head=exact(s,24)
            w,h=struct.unpack('>HH',head[:4]); bpp=head[4]//8
            length=struct.unpack('>I',head[20:24])[0]
            assert bpp in (1,2,4) and w>=320 and h>=240 and length<=4096
            exact(s,length)
            s.sendall(struct.pack('>BBHII',2,0,2,0,0xC0A1E5CE))  # Raw and extended clipboard.
            # Verify that the real server recognized the clipboard extension.
            while True:
                assert exact(s,1)==b'\x03'
                n=struct.unpack('>i',exact(s,7)[3:])[0]
                assert 0<=abs(n)<=1048576
                caps=exact(s,abs(n))
                if n<0 and len(caps)>=4 and struct.unpack('>I',caps[:4])[0]&0x01000000: break
            print('PASS negotiated extended clipboard capability',flush=True)
            x,y=110,145  # fixture's large client area near top-left, after Windows titlebar
            print('PASS '+role+' pre-input framebuffer bytes',frame(s,bpp,x,y),flush=True)
            s.sendall(struct.pack('>BBHH',5,1,x,y)+struct.pack('>BBHH',5,0,x,y))
            time.sleep(.2)
            s.sendall(struct.pack('>BBHI',4,1,0,ord('x'))+struct.pack('>BBHI',4,0,0,ord('x')))
            text=MARKER.encode('ascii')
            s.sendall(struct.pack('>B3xI',6,len(text))+text)
            ext=(EXT_MARKER+'\0').encode('utf-8')
            body=struct.pack('>I',0x10000001)+zlib.compress(struct.pack('>I',len(ext))+ext)
            s.sendall(struct.pack('>B3xi',6,-len(body))+body)
            # UltraVNC's actual permission request is AbortFileTransfer with
            # a nonzero parameter, and Access is the server reply.
            s.sendall(struct.pack('>BBHII',7,7,1,0,0))
            while True:
                kind=exact(s,1)[0]
                if kind==7:
                    subtype,param,size,length=struct.unpack('>BHII',exact(s,11))
                    assert subtype==14 and length==0
                    assert size==(1 if role=='operator' else 0xffffffff), (role,size)
                    break
                if kind==3:
                    size=struct.unpack('>i',exact(s,7)[3:])[0]
                    assert 0<=abs(size)<=1048576
                    exact(s,abs(size))
                    continue
                if kind==2: continue
                raise AssertionError('Unexpected message while checking file access: '+str(kind))
            print('PASS raw '+role+' file transfer authorization',flush=True)
            # Even ignoring the negative authorization response, observer must
            # not be able to create a directory inside the disposable FT root.
            path=str(FILE_ROOT/('argon-role-'+role)).encode('ascii')
            s.sendall(bytes((7,10))+struct.pack('<H',1)+struct.pack('>II',0,len(path))+path)
            if role=='operator':
                while True:
                    kind=exact(s,1)[0]
                    if kind==7:
                        subtype,param,size,length=struct.unpack('>BHII',exact(s,11))
                        assert subtype==11 and size==0 and exact(s,length)==path
                        break
                    assert kind==3
                    size=struct.unpack('>i',exact(s,7)[3:])[0]
                    assert 0<=abs(size)<=1048576
                    exact(s,abs(size))
                print('PASS raw operator created disposable directory',flush=True)
            # Explicitly request again after unauthorized operations; screen
            # access must remain usable, not merely authenticate then disconnect.
            print('PASS '+role+' post-input framebuffer bytes',frame(s,bpp,x,y),flush=True)
            time.sleep(1)


if __name__=='__main__':
    mode=sys.argv[1]
    if mode=='fixture': fixture()
    elif mode=='reset': reset()
    elif mode.startswith('verify-'): verify(mode[7:])
    elif mode.startswith('raw-'): raw(mode[4:])
    else: raise SystemExit('Unknown role test mode')
