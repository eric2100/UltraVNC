"""One authenticated pair, one WinVNC update and one file-transfer session.
No user-selected hosts or ports. Only the two isolated release test runners.
"""
import asyncio as a
from datetime import datetime, timezone
from pathlib import Path
import json, os, secrets, socket, string, sys
from contextlib import suppress

HOST = '127.0.0.1'
PORT = 5900
SERVER = os.environ['LAB_ROLE'] == 'server'
ROOT = Path(os.environ['RUNNER_TEMP'])
os.environ['VIEWER_EXE'] = r'C:\UVNCTest\viewer\vncviewer.exe'
PY = [sys.executable, '-u', 'transfer.py']
PS = ['pwsh','-NoProfile','-NonInteractive','-File']
tasks = set()

def stamp(msg):
    now = datetime.now(timezone.utc).isoformat(timespec='milliseconds')
    print(now, msg, flush=True)
    with open(os.environ['GITHUB_STEP_SUMMARY'],'a',encoding='utf-8') as f:
        print(f'- {now} {msg}', file=f)

async def execute(*args):
    p = await a.create_subprocess_exec(*args)
    try:
        if await p.wait():
            raise RuntimeError('Child failed: ' + ' '.join(args[1:]))
    finally:
        if p.returncode is None:
            p.kill()
            await p.wait()

async def run(ps, *args):
    await execute(*PS, ps, *args)

async def transfer(mode):
    await execute(*PY, mode)

async def wait_flag(proc, name):
    async with a.timeout(180):
        while not Path(name).exists():
            if proc.done():
                await proc
                raise RuntimeError('Missing '+name)
            await a.sleep(.12)

def spawn(coro):
    t=a.create_task(coro)
    tasks.add(t)
    return t

async def session(conn, index, accepted=None):
    """Each QUIC stream carries exactly one actual Viewer/Server socket pair."""
    if SERVER:
        bi = await conn.accept_bi()
        tx, rx = bi.send(), bi.recv()
        if await rx.read_exact(1) != bytes([index]): raise RuntimeError('Unexpected session')
        reader, writer = await a.open_connection(HOST,PORT)
    else:
        reader,writer = await accepted
        bi = await conn.open_bi()
        tx, rx = bi.send(), bi.recv()
        await tx.write_all(bytes([index]))
    stamp(f'RFB session {index} connected, loopback only')
    count=[0,0]
    prefix=bytearray()
    async def outbound():
        try:
            while True:
                data=await reader.read(262144)
                if not data: break
                if SERVER and index<=6 and len(prefix)<22:
                    prefix.extend(data[:22-len(prefix)])
                    if len(prefix)==22:
                        print('Negotiation',prefix.hex())
                        assert prefix[12:14]==bytes([1,19])
                        assert prefix[17:22]==bytes([1,0,0,1,6])
                        stamp("PASS only VeNCrypt and X509-Plain advertised")
                await tx.write_all(data)
                count[0]+=len(data)
        except (ConnectionResetError,ConnectionAbortedError): pass
        finally:
            await tx.finish()
    async def inbound():
        try:
            while True:
                data=await rx.read(262144)
                if not data: break
                writer.write(data)
                await writer.drain()
                count[1]+=len(data)
        except (ConnectionResetError,ConnectionAbortedError): pass
        finally:
            writer.close()
    sends,reads=a.create_task(outbound()),a.create_task(inbound())
    try:
        done,pending=await a.wait([sends,reads],return_when=a.FIRST_COMPLETED)
        direction='local TCP' if sends in done else 'peer'
        stamp(f'RFB session {index} closed by {direction}, sent={count[0]}, received={count[1]} bytes')
        if pending: await a.wait(pending,timeout=4)
        for t in (sends,reads):
            if t.done(): t.result()
        if SERVER and index<=6 and len(prefix)!=22: raise RuntimeError("Missing negotiation")
        if index in (1,2,3,4,8) and max(count)<4096: raise RuntimeError("Missing screen traffic")
        if min(count)==0: raise RuntimeError('Empty RFB session')
    finally:
        writer.close()
        sends.cancel()
        reads.cancel()
        await a.gather(sends,reads,return_exceptions=True)

async def send(byte):
    async with lock: await ctl_out.write_all(byte)

async def expect(byte):
    while True:
        result=await ctl_in.read_exact(1)
        if result==byte: return
        if result!=b'.': raise RuntimeError('Unexpected peer phase')

async def keepalive():
    while True:
        await a.sleep(4)
        await send(b'.')

async def login(conn,index,case):
    if SERVER:
        await send(b'G')
        await session(conn,index)
        await expect(b'D')
    else:
        await expect(b'G')
        accepted=a.get_running_loop().create_future()
        def attach(r,w):
            accepted.set_result((r,w))
            listener.close()
        listener=await a.start_server(attach,HOST,PORT,family=socket.AF_INET)
        async with listener:
            wire=spawn(session(conn,index,accepted))
            await execute(sys.executable,'-u','observer_role.py' if case.startswith('raw-') else 'login.py',case)
            await a.wait_for(wire,25)
        await send(b'D')
    await a.sleep(3)

async def paste_session(conn):
    """New desktop session, no file manager or clipboard shared between VMs."""
    if SERVER:
        verify=spawn(execute(sys.executable, '-u', 'paste.py', 'server'))
        await wait_flag(verify,'paste-ready.flag')
        wire=spawn(session(conn,9))
        await send(b'P')
        await wait_flag(verify,'paste-files.flag')
        stamp('Verified Unicode on the server')
        await send(b'F')
        await verify
        if not Path('paste-received.flag').exists(): raise RuntimeError('Server did not verify bitmap')
        await send(b'Y')
        await expect(b'Z')
        await a.wait_for(wire,25)
    else:
        await expect(b'P')
        accepted=a.get_running_loop().create_future()
        def attach(r,w):
            if accepted.done():
                w.close()
                return
            accepted.set_result((r,w))
            listener.close()
        listener=await a.start_server(attach,HOST,PORT,family=socket.AF_INET)
        async with listener:
            wire=spawn(session(conn,9,accepted))
            proc=spawn(execute(sys.executable, '-u','paste.py', 'viewer'))
            await expect(b'F')
            Path('paste-files.flag').touch()
            await expect(b'Y')
            Path('paste-confirmed.flag').touch()
            await proc
            await a.wait_for(wire,25)
        await send(b'Z')
    stamp('PASS direct Ctrl+V from Viewer to foreground remote test window, Unicode and DIBV5')

async def download_session(conn):
    """Round-trip a compact multi-file fixture using the actual transfer window."""
    if SERVER:
        for name in ('up','probe'):
            (Path(r'C:\UV47Data') / name).mkdir()
        verify=spawn(transfer('server'))
        wire=spawn(session(conn,10))
        await send(b'T')
        await verify
        await a.wait_for(wire,25)
        await expect(b'U')
    else:
        await expect(b'T')
        accepted=a.get_running_loop().create_future()
        def attach(r,w):
            if accepted.done():
                w.close()
                return
            accepted.set_result((r,w))
            listener.close()
        listener=await a.start_server(attach,HOST,PORT,family=socket.AF_INET)
        async with listener:
            wire=spawn(session(conn,10,accepted))
            await transfer('viewer')
            await a.wait_for(wire,25)
        await send(b'U')
    stamp('PASS real Viewer upload/download round trip with unchanged TCP session')

async def scenario(conn):
    global ctl_out,ctl_in,lock
    lock=a.Lock()
    stream=await (conn.accept_bi() if SERVER else conn.open_bi())
    ctl_out,ctl_in = stream.send(),stream.recv()
    if SERVER:
        if await ctl_in.read_exact(1)!=b'A': raise RuntimeError('Bad start')
        password=''.join(secrets.choice(string.ascii_letters+string.digits) for _ in range(8))
        await ctl_out.write_all(password.encode('ascii'))
    else:
        await send(b'A')
        password=(await ctl_in.read_exact(8)).decode('ascii')
    print('::add-mask::'+password, flush=True)
    os.environ['UVNC_TEST_PASSWORD']=password
    if SERVER:
        secret=secrets.token_hex(10)
        await send(secret.encode())
    else:
        secret=(await ctl_in.read_exact(20)).decode()
    print('::add-mask::'+secret)
    os.environ['LAB_SECRET']=secret
    if SERVER:
        observer_secret=secrets.token_hex(64)
        await send(observer_secret.encode())
    else:
        observer_secret=(await ctl_in.read_exact(128)).decode()
    print('::add-mask::'+observer_secret)
    assert observer_secret!=secret
    os.environ['LAB_OBSERVER_SECRET']=observer_secret
    keep=spawn(keepalive())
    stamp('Windows host '+socket.gethostname()+' joined the isolated test pair')
    if SERVER:
        Path(r'C:\UV47Data').mkdir()
        await run('upgrade.ps1','-Phase','Provision')
        await send(b'S'+Path('pin.txt').read_bytes())
    else:
        await run('viewer.ps1')
        await expect(b'S')
        os.environ['UVNC_REQUIRED_CERT_SHA256']=(await ctl_in.read_exact(64)).decode()
    fixture=None
    try:
        if SERVER:
            fixture=await a.create_subprocess_exec(sys.executable,'-u','observer_role.py','fixture')
            async with a.timeout(35):
                while not (ROOT/'uvnc-role-ready.json').exists():
                    if fixture.returncode is not None: raise RuntimeError('Permission fixture exited')
                    await a.sleep(.15)
        for index,case in enumerate(['valid','observer','raw-operator','raw-observer','pin','wrong'],1):
            if SERVER and case.startswith('raw-'):
                await execute(sys.executable,'-u','observer_role.py','reset')
            await a.wait_for(login(conn,index,case),110)
            if SERVER and case.startswith('raw-'):
                await execute(sys.executable,'-u','observer_role.py','verify-'+case[4:])
            stamp('PASS '+case)
    finally:
        if fixture is not None and fixture.returncode is None:
            fixture.terminate()
            await fixture.wait()
    if SERVER:
        await run('legacy.ps1')
    for index,case in [(7,'no-fallback'),(8,'legacy')]:
        await a.wait_for(login(conn,index,case),100)
        stamp('PASS '+case)
    os.environ.pop('UVNC_REQUIRED_CERT_SHA256',None)
    await a.wait_for(paste_session(conn),390)
    os.environ['UVNC_LAB_COMPACT_DOWNLOAD']='1'
    await a.wait_for(download_session(conn),640)
    keep.cancel()
    await a.sleep(2)

async def exercise(conn):
    check=spawn(scenario(conn))
    try:
        async with a.timeout(2840):
            while not check.done():
                for t in list(tasks):
                    if t.done() and not t.cancelled() and t.exception(): raise t.exception()
                if conn.close_reason() and not check.done():
                    await a.sleep(3)
                    if not check.done(): raise RuntimeError('Other runner disconnected from the QA pair')
                await a.sleep(.4)
            await check
    finally:
        for t in tasks: t.cancel()
        await a.gather(*tasks,return_exceptions=True)

