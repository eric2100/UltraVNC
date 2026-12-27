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
    async def outbound():
        try:
            while True:
                data=await reader.read(262144)
                if not data: break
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
        if min(count)==0: raise RuntimeError('Empty RFB session')
    finally:
        writer.close()
        sends.cancel()
        reads.cancel()
        await a.gather(sends,reads,return_exceptions=True)

async def viewer_session(conn,index):
    accepted=a.get_running_loop().create_future()
    def attach(r,w):
        if accepted.done():
            w.close()
            raise RuntimeError('Unexpected second Viewer TCP connection')
        accepted.set_result((r,w))
        listener.close()
    listener=await a.start_server(attach,HOST,PORT,family=socket.AF_INET)
    async with listener:
        wire=spawn(session(conn,index,accepted))
        client=spawn(transfer('observe' if index==1 else 'viewer'))
        await wait_flag(client,'connected.flag' if index==1 else 'reconnected.flag')
        stamp(f'Authenticated UltraVNC desktop session {index}')
        if index==1: await send(b'C')
        else: await send(b'R')
        await client
        await a.wait_for(wire,25)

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

async def paste_session(conn):
    """New desktop session, no file manager or clipboard shared between VMs."""
    if SERVER:
        verify=spawn(execute(sys.executable, '-u', 'paste.py', 'server'))
        await wait_flag(verify,'paste-ready.flag')
        wire=spawn(session(conn,3))
        await send(b'P')
        await wait_flag(verify,'paste-files.flag')
        stamp('Verified the pasted files on the server')
        await send(b'F')
        await verify
        if not Path('paste-received.flag').exists(): raise RuntimeError('Server did not verify pasted folder')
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
            wire=spawn(session(conn,3,accepted))
            proc=spawn(execute(sys.executable, '-u','paste.py', 'viewer'))
            await expect(b'F')
            Path('paste-files.flag').touch()
            await expect(b'Y')
            Path('paste-confirmed.flag').touch()
            await proc
            await a.wait_for(wire,25)
        await send(b'Z')
    stamp('PASS direct Ctrl+V from Viewer to foreground remote Explorer, files and folder')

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
    keep=spawn(keepalive())
    stamp('Windows host '+socket.gethostname()+' joined the isolated test pair')
    if SERVER:
        await transfer('prepare')
        await run('upgrade.ps1','-Phase','Provision')
        await send(b'S')
        stream1=spawn(session(conn,1))
        await expect(b'C')
        stamp('Old Viewer session active, starting real remote update')
        update_error=None
        try:
            await run('upgrade.ps1','-Phase','Upgrade')
        except RuntimeError as exc:
            # Continue *only* if the actual service is already running the
            # candidate. Preserve the failure even if later tests pass.
            await run('upgrade.ps1','-Phase','Inspect')
            update_error=exc
        await a.wait_for(stream1,30)
        if update_error is None:
            report=json.loads((ROOT/'uvnc-remote-result.json').read_text(encoding='utf-8-sig'))
            stamp('Remote update results '+json.dumps(report))
        else: stamp('Remote update validation FAILED. Continuing with independent transfer diagnostics.')
        verify=spawn(transfer('server'))
        stream2=spawn(session(conn,2))
        await send(b'U')
        await expect(b'R')
        stamp('Viewer authenticated after service restart')
        await verify
        await expect(b'D')
        await a.wait_for(stream2,30)
        await send(b'V')
        await expect(b'K')
    else:
        await run('viewer.ps1')
        await expect(b'S')
        await viewer_session(conn,1)
        await expect(b'U')
        await viewer_session(conn,2)
        await send(b'D')
        await expect(b'V')
        await send(b'K')
    stamp('PASS new desktop, 90 MiB each way and final small file transfers')
    await a.sleep(3)
    await a.wait_for(paste_session(conn), 390)
    if SERVER and update_error is not None: raise update_error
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

