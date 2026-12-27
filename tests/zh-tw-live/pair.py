"""One GitHub Actions attempt, two mutually pinned ephemeral test endpoints."""
import asyncio, os, secrets, sys, socket
from pathlib import Path
import iroh

ROLE = os.environ['LAB_ROLE']
SERVER = ROLE == 'server'
ALPN = b'uvnc-qa/' + os.environ['PAIR'].encode('ascii')
KEY = Path(os.environ['RUNNER_TEMP']) / 'uvnc-test.key'
if os.environ.get('GITHUB_REPOSITORY') != 'eric2100/UltraVNC' or os.environ.get('RUNNER_OS') != 'Windows' or os.environ.get('GITHUB_ACTIONS') != 'true':
    raise SystemExit('Isolated fork CI only')

async def paired(ep):
    addr = iroh.EndpointTicket.from_string(Path('peer/public.txt').read_text().strip()).endpoint_addr()
    if str(ep.id()) == str(addr.id()):
        raise RuntimeError("Expected two distinct identities")
    if SERVER:
        # A queued attempt can already be expired by the time the second
        # runner starts. Retry handshakes only, never the VNC session.
        for attempt in range(12):
            inc = await ep.accept_next()
            if inc is None: raise RuntimeError('Endpoint closed')
            try:
                accepting = await inc.accept()
                conn = await asyncio.wait_for(accepting.connect(), 35)
                if str(conn.remote_id()) == str(addr.id()): break
                conn.close(1,b"Not paired")
            except Exception as e:
                print('Expired pre-test connection',attempt,type(e).__name__)
                if attempt==11: raise
        else: raise RuntimeError('Peer authentication failed')
    else:
        for attempt in range(10):
            try:
                conn = await asyncio.wait_for(ep.connect(addr, ALPN), 40)
                break
            except Exception as e:
                print("Waiting for server peer", attempt, type(e).__name__)
                if attempt == 9: raise
                await asyncio.sleep(2)
    if str(conn.remote_id()) != str(addr.id()):
        raise RuntimeError('Unpaired CI peer')
    return conn

async def probe(conn):
    data = b'UVNC-QA-12345678' * 65536
    if SERVER:
        stream = await conn.accept_bi()
        assert await stream.recv().read_to_end(len(data)+1) == data
        await stream.send().write_all(data)
        await stream.send().finish()
    else:
        stream = await conn.open_bi()
        await stream.send().write_all(data)
        await stream.send().finish()
        assert await stream.recv().read_to_end(len(data)+1) == data
    await asyncio.sleep(2)
    print('PASS two-way 1 MiB encrypted transport', [(p.is_ip,p.is_relay,p.rtt_ms) for p in conn.paths() if p.is_selected])

async def main():
    print(ROLE, socket.gethostname(),sys.argv[1])
    iroh.iroh_ffi.uniffi_set_event_loop(asyncio.get_running_loop())
    if sys.argv[1]=='identity': KEY.write_bytes(secrets.token_bytes(32))
    ep = await iroh.Endpoint.bind(iroh.EndpointOptions(secret_key=KEY.read_bytes(),alpns=[ALPN] if SERVER else None))
    try:
        await asyncio.wait_for(ep.online(),65)
        if sys.argv[1]=='identity':
            public = iroh.EndpointAddr(ep.id(),ep.addr().relay_url(),[])
            Path('public.txt').write_text(str(iroh.EndpointTicket.from_addr(public)))
            return
        KEY.unlink()
        conn = await asyncio.wait_for(paired(ep),240)
        print('PASS authenticated Windows pair', [(p.is_ip,p.is_relay,p.rtt_ms) for p in conn.paths() if p.is_selected])
        if sys.argv[1]=='probe': await asyncio.wait_for(probe(conn),70)
        else:
            from lab import exercise
            await exercise(conn)
    finally:
        await ep.close()
if __name__=='__main__':
    asyncio.run(main())

