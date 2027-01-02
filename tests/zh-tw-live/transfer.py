"""Two GitHub-hosted Windows VMs, unmodified release Viewer/WinVNC.
Reuse the PR443 GUI driver. No shared data directories or retries.
Run prepare + server on the VM with the service. Run observe + viewer
on the other VM with a test-only loopback endpoint to the service.
"""
import ctypes
import hashlib
import os
from pathlib import Path
import random
import subprocess
import sys
import tempfile
import threading
import time

import psutil
from pywinauto.controls.common_controls import ListViewWrapper
from pywinauto.timings import Timings
import win32gui as gui
import win32process

HOST = "127.0.0.1"
PORT = int(os.environ.get("VNC_PORT", "5900"))
LIMIT = int(os.environ.get("TRANSFER_SECONDS", "1200"))
ROOT = Path(r"C:\UV47Data")
TOTAL = 90 * 1024 * 1024
PROBE = {"0001-data.bin"}
LOCAL, REMOTE, LPATH, RPATH = 1063, 1064, 1039, 1041
SEND, GET = 1029, 1032
Timings.after_listviewselect_wait = 0
now = time.monotonic
user = ctypes.windll.user32
user.SendMessageW.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_size_t, ctypes.c_void_p]
user.SendMessageW.restype = ctypes.c_ssize_t


def require(condition, reason):
    if not condition:
        raise RuntimeError(reason)


def windows(pid):
    handles = []
    def collect(hwnd, _):
        if win32process.GetWindowThreadProcessId(hwnd)[1] == pid:
            handles.append(hwnd)
        return True
    gui.EnumWindows(collect, 0)
    return handles


def child(hwnd, code):
    return user.GetDlgItem(hwnd, code)


def read_text(hwnd):
    buf = ctypes.create_unicode_buffer(600)
    if hwnd:
        user.SendMessageW(hwnd, 13, len(buf), buf)
    return buf.value


def wait(label, check, seconds=90, guard=None):
    limit = now() + seconds
    while now() < limit:
        if guard:
            guard()
        result = check()
        if result:
            return result
        time.sleep(0.15)
    raise TimeoutError(label)


def summary(text):
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as out:
        out.write(text + "\n")


def prepare():
    ROOT.mkdir()  # never overwrite an existing test or any unrelated files
    for name in ("up", "probe"):
        (ROOT / name).mkdir()
    print("Prepared two empty destination directories in", ROOT)


def payload(directory=None):
    if os.environ.get("UVNC_LAB_COMPACT_DOWNLOAD") == "1":
        expected = {}
        for i in range(1,65):
            suffix = " 繁體中文 spaced.bin" if i%5==0 else "-data.bin"
            name = f"{i:04d}{suffix}"
            size = 8388608 if i==1 else (0 if i==63 else 65536)
            data = random.Random(f"uvnc:{os.environ['GITHUB_RUN_ID']}:{i}").randbytes(size)
            expected[name]=(len(data),hashlib.sha256(data).hexdigest())
            if directory:
                (directory/name).write_bytes(data)
        require(len(expected)==64 and sum(v[0] for v in expected.values())==8388608+62*65536,
                "compact download fixture invariant")
        return expected
    # PR443 Flat distribution: two empty files, a 16 MiB file, multiple
    # 4 MiB and smaller files, Unicode names, and names containing spaces.
    # The run-specific seed lets the receiver derive its manifest without
    # ever staging a second copy of the source files on the receiving VM.
    tail = {
        1018: (0, "-empty.bin"), 1019: (0, " 空白檔案.txt"),
        1020: (512, "-after-empty.bin"), 1021: (1024, "-before.bin"),
        1022: (16384, "-read.bin"), 1023: (4096, "-after.bin"),
        1024: (4096, "-last.bin"),
    }
    expected = {}
    for i in range(1, 1025):
        suffix = (" 批次傳檔 測試.bin" if i % 11 == 0 else
                  " file with spaces.bin" if i % 7 == 0 else "-data.bin")
        kib, suffix = tail.get(i, (1024 if i == 1 else 64, suffix))
        name = f"{i:04d}{suffix}"
        data = random.Random(f"uvnc:{os.environ['GITHUB_RUN_ID']}:{i}").randbytes(kib * 1024)
        expected[name] = (len(data), hashlib.sha256(data).hexdigest())
        if directory:
            with (directory / name).open("xb") as stream:
                stream.write(data)
    require(len(expected) == 1024 and sum(v[0] for v in expected.values()) == TOTAL,
            "90 MiB fixture invariant")
    return expected


def verify(directory, expected, label):
    files = {entry.name for entry in directory.iterdir()}
    require(files == set(expected), f"{label}: missing={sorted(set(expected) - files)[:4]} "
                                   f"unexpected={sorted(files - set(expected))[:4]}")
    inventory = hashlib.sha256()
    total = 0
    for name, (size, digest) in sorted(expected.items()):
        path = directory / name
        require(path.is_file() and not path.is_symlink() and path.stat().st_size == size,
                f"Invalid size or file type for {name}")
        actual = hashlib.sha256(path.read_bytes()).hexdigest()
        require(actual == digest, f"{label}: SHA-256 mismatch {name}")
        inventory.update(f"{name}\0{size}\0{actual}\n".encode("utf-8"))
        total += size
    print(f"VERIFIED {label}: {len(files)} files {total} bytes, all SHA-256 MATCH, "
          f"manifest {inventory.hexdigest()}")
    summary(f"- {label} — {len(files)} files, {total} bytes, all SHA-256 match. "
            f"Manifest " + chr(96) + inventory.hexdigest() + chr(96))


def service_peer():
    # Only the service's local leg of the private transport is visible here.
    peers = [s for s in psutil.net_connections("tcp4") if s.status == "ESTABLISHED"
             and s.laddr == (HOST, PORT) and s.raddr.ip == HOST and s.pid
             and psutil.Process(s.pid).name().lower() == "winvnc.exe"]
    require(len(peers) == 1, f"Expected one established WinVNC peer, got {len(peers)}")
    return peers[0].pid, peers[0].raddr.port


def receive():
    expected = payload()
    summary("### Server — real WinVNC filesystem")
    peer = None
    started = now()
    samples = 0
    for name, manifest in (("up", expected), ("probe", {k: expected[k] for k in PROBE})):
        dest = ROOT / name
        last_log = 0
        while True:
            files = set(os.listdir(dest))
            if peer is None and files:
                peer = service_peer()
                print("WinVNC pid, peer port", peer)
            if peer is not None:
                require(service_peer() == peer, "WinVNC connection changed during the transfer")
                samples += 1
            if now() - last_log > 15:
                print(f"WinVNC {name}: {len(files.intersection(manifest))}/{len(manifest)} files, "
                      f"elapsed={now()-started:.1f}s")
                last_log = now()
            if files == set(manifest) and all((dest / n).stat().st_size == s for n, (s, _) in manifest.items()):
                break
            if now() - started > 2 * LIMIT + 300:
                raise TimeoutError(f"Waiting for {name}, missing {sorted(set(manifest)-files)[:4]}")
            time.sleep(0.5)
        verify(dest, manifest, f"Server received {name}")
    require(peer and service_peer() == peer and samples > 1, "Server connection not stable")
    print(f"PASS original WinVNC pid & port {peer}, samples={samples} up to last probe")
    summary(f"- Same WinVNC PID and peer port through the upload and subsequent probe, {samples} samples.")


def connections(viewer):
    return sorted(s.laddr.port for s in psutil.net_connections("tcp4")
                  if s.status == "ESTABLISHED" and s.pid == viewer.pid
                  and s.raddr == (HOST, PORT) and s.laddr.ip == HOST)


class Session:
    def __init__(self, viewer):
        self.viewer = viewer
        self.ports = wait("no Viewer to private transport socket", lambda: connections(viewer),
                          guard=lambda: require(viewer.poll() is None, "Viewer exited during startup"))
        require(len(self.ports) == 1, "unexpected parallel connections")
        self.done = threading.Event()
        self.failure = None
        self.lost = threading.Event()
        self.samples = 0
        self.dialog = None
        self.thread = threading.Thread(target=self.monitor, daemon=True)
        self.thread.start()
        print(f"Connected Viewer pid={viewer.pid} {HOST}:{self.ports[0]} to private endpoint {HOST}:{PORT}")

    def monitor(self):
        try:
            while not self.done.wait(0.2):
                current = connections(self.viewer)
                self.samples += 1
                if current != self.ports:
                    self.failure = f"Connection absent or changed: initial={self.ports} current={current}"
                    self.lost.set()
                    print(self.failure)
                    return
        except Exception as exc:
            self.failure = f"Socket monitor failed: {exc}"

    def check(self):
        require(self.failure is None, self.failure)
        require(self.viewer.poll() is None, "Viewer or Server terminated")
        if self.dialog:
            require(gui.IsWindow(self.dialog), "File Transfer dialog closed")

    def stamp(self):
        cmd = ("$ErrorActionPreference='Stop'; (Get-NetTCPConnection -State Established "
               f"-OwningProcess {self.viewer.pid} -LocalPort {self.ports[0]} -RemotePort {PORT}"
               ").CreationTime.ToUniversalTime().Ticks")
        value = subprocess.check_output(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", cmd],
                                        timeout=30, text=True).strip()
        require(value.isdigit() and int(value) > 0, "No TCP creation timestamp")
        return value

    def desktop(self):
        self.started = self.stamp()
        main = wait("Viewer main window", lambda: next((h for h in windows(self.viewer.pid)
                    if gui.GetClassName(h) == "VNCMDI_Window" and gui.IsWindowVisible(h)), None), guard=self.check)
        time.sleep(3)
        self.check()
        require(self.samples and self.stamp() == self.started, "Unstable initial connection")
        print(f"Authenticated VNC desktop visible, original TCP creation ticks={self.started}")
        return main

    def open(self, main):
        gui.PostMessage(main, 0x112, 50100, 0)  # WM_SYSCOMMAND / ID_FILETRANSFER
        self.dialog = wait("File Transfer dialog", lambda: next((h for h in windows(self.viewer.pid)
                           if child(h, LOCAL) and child(h, REMOTE)), None), guard=self.check)
        time.sleep(3)
        self.check()
        print(f"File Transfer dialog open, TCP creation ticks={self.started}")

    def ctrl(self, code):
        h = child(self.dialog, code)
        require(h, f"Missing control {code}")
        return h

    def listing(self, side):
        return ListViewWrapper(self.ctrl(side))

    def navigate(self, side, path, count):
        self.check()
        view = self.listing(side)
        for idx in range(view.item_count()):
            if gui.SendMessage(view.handle, 0x102c, idx, 2) & 2:  # LVM_GETITEMSTATE
                view.get_item(idx).deselect()
        edit = self.ctrl(LPATH if side == LOCAL else RPATH)
        value = str(path) + "\\"
        user.SendMessageW(edit, 12, 0, ctypes.c_wchar_p(value))
        user.SendMessageW(edit, 0x100, 13, None)  # VK_RETURN in the path bar
        time.sleep(1)
        def loaded():
            return (read_text(edit).lower().rstrip("\\") == str(path).lower() and
                    view.item_count() in (count, count + 1) and gui.IsWindowEnabled(view.handle))
        wait(f"Directory not loaded: {path}", loaded, guard=self.check)
        print(f"Pane {side} loaded {path}, rows={view.item_count()}")

    def select(self, side, names):
        view = self.listing(side)
        gui.SendMessage(self.dialog, 0x28, view.handle, 1)  # WM_NEXTDLGCTL
        found = set()
        for idx in range(view.item_count()):
            if idx % 64 == 0:
                self.check()
            row = view.get_item(idx)
            name = row.text()
            if name in names:
                row.select()
                found.add(name)
            elif gui.SendMessage(view.handle, 0x102c, idx, 2) & 2:
                row.deselect()
        missing = names - found
        require(not missing, f"{len(missing)} missing from pane, example {sorted(missing)[:3]}")
        count = gui.SendMessage(view.handle, 0x1032, 0, 0)  # LVM_GETSELECTEDCOUNT
        require(count == len(names), f"Selection {count}, expected {len(names)}")
        print(f"Selected {count} individual files in pane {side}")

    def transfer(self, label, local, remote, manifest, upload):
        self.check()
        names = set(manifest)
        if not upload:
            require(not any(local.iterdir()), "Local destination not empty")
        self.navigate(LOCAL, local, len(names) if upload else 0)
        self.navigate(REMOTE, remote, 0 if upload else len(names))
        self.select(LOCAL if upload else REMOTE, names)
        button = self.ctrl(SEND if upload else GET)
        wait("Transfer button not ready", lambda: gui.IsWindowEnabled(button)
             and gui.IsWindowVisible(button), 30, self.check)
        self.check()
        started = now()
        last_log = 0
        print(f"{label}: one click, {len(names)} files, local={local} remote={remote}")
        gui.PostMessage(button, 0xF5, 0, 0)  # BM_CLICK
        pane = self.ctrl(REMOTE if upload else LOCAL)
        while True:
            self.check()
            # Normal GUI refreshes the remote listing at the end of an upload
            # and the local listing after a download. A single probe file can
            # finish between two samples, so don't insist on seeing "busy".
            ready = gui.IsWindowEnabled(pane) and gui.IsWindowVisible(button)
            rows = gui.SendMessage(pane, 0x1004, 0, 0) if ready else -1  # LVM_GETITEMCOUNT
            if now() - last_log > 15:
                info = read_text(self.ctrl(1036))[:110]
                count = "remote" if upload else str(len(names.intersection(os.listdir(local))))
                print(f"{label}: {now()-started:.1f}s, rows={rows}, completed={count}, "
                      f"status={info}, socket samples={self.samples}")
                last_log = now()
            if ready and rows in (len(names), len(names) + 1):
                if upload:
                    # One row can be the parent directory, so require the
                    # expected leaf for a very small batch.
                    if len(names) > 1 or any(self.listing(REMOTE).get_item(i).text()
                                             in names for i in range(rows)):
                        break
                elif set(os.listdir(local)) == names:
                    break
            if now() - started > LIMIT:
                raise TimeoutError(f"{label}: file transfer did not finish, rows={rows}")
            time.sleep(0.35)
        elapsed = now() - started
        time.sleep(2)
        self.check()
        if not upload:
            verify(local, manifest, label)
        require(self.stamp() == self.started, "TCP connection replaced")
        self.check()
        print(f"{label}: GUI completed, elapsed={elapsed:.2f}s, original TCP ticks={self.started}, "
              f"socket samples={self.samples}")
        summary(f"- {label} — {len(names)} files in {elapsed:.2f} s, original TCP ticks {self.started}.")


def exercise(session, main):
    with tempfile.TemporaryDirectory(dir=os.environ["RUNNER_TEMP"], prefix="UV47-") as directory:
        base = Path(directory)
        for name in ("flat", "down", "probe", "check"):
            (base / name).mkdir()
        flat = base / "flat"
        expected = payload(flat)
        probe = {k: expected[k] for k in PROBE}
        summary("### Viewer — two Windows runners, one post-upgrade RFB session")
        verify(flat, expected, "Source")
        session.open(main)
        session.transfer("Upload", flat, ROOT / "up", expected, True)
        session.transfer("Download of those same files", base / "down", ROOT / "up", expected, False)
        for name in probe:
            (base / "probe" / name).write_bytes((flat / name).read_bytes())
        session.transfer("Probe upload", base / "probe", ROOT / "probe", probe, True)
        session.transfer("Probe return", base / "check", ROOT / "probe", probe, False)
        verify(flat, expected, "Source after round trip")
        session.check()
        require(session.stamp() == session.started and session.samples > 1, "Connection not stable")
        print(f"PASS same TCP connection through all batches and probes, {session.samples} samples")
        summary(f"- PASS — no reconnection through both batches and probes, {session.samples} TCP samples.")


def run_viewer(observe):
    exe = Path(os.environ["VIEWER_EXE"]).resolve(strict=True)
    require(exe.name.lower() == "vncviewer.exe", "Expected vncviewer.exe")
    pwd = os.environ["UVNC_TEST_PASSWORD"]
    require(pwd and len(pwd) <= 8, "Expected short-lived VNC test credential")
    print("::add-mask::" + pwd)
    viewer = subprocess.Popen([exe, "-nostatus", "-disableclipboard", "-autoacceptnodsm",
                               "-prefervncauth", "-reconnectcounter", "0", "-autoreconnect", "0",
                               "-password", pwd, f"{HOST}::{PORT}"], cwd=exe.parent)
    session = None
    try:
        session = Session(viewer)
        main = session.desktop()
        flag = Path("connected.flag" if observe else "reconnected.flag")
        with flag.open("x", encoding="ascii") as out:
            out.write(str(session.started))
        if observe:
            started = now()
            wait("Original connection stayed up during upgrade", session.lost.is_set, 600,
                 guard=lambda: require(not session.failure or session.lost.is_set(), session.failure))
            require(not connections(viewer), "Unexpected automatic replacement connection")
            print(f"EXPECTED LOSS of original TCP connection {now()-started:.2f}s after ready signal; "
                  f"sample count={session.samples}")
            summary("### Remote upgrade\n\n"
                    f"- Authenticated desktop on the old server. The original connection closed "
                    f"{now()-started:.2f} s after the ready signal. Viewer auto-reconnect disabled.")
        else:
            exercise(session, main)
    except Exception:
        if session and session.dialog and gui.IsWindow(session.dialog):
            for code in (LPATH, RPATH, 1072, 1073, 1075, 1036):
                h = child(session.dialog, code)
                if h and not user.IsHungAppWindow(h):
                    print(f"Control {code}: {read_text(h)[:160]}")
        for h in windows(viewer.pid):
            if gui.IsWindowVisible(h):
                print("Visible test window", viewer.pid, gui.GetClassName(h), gui.GetWindowText(h)[:120])
        raise
    finally:
        if session:
            session.done.set()
            session.thread.join(3)
        if viewer.poll() is None:
            viewer.terminate()
            viewer.wait(timeout=10)


if __name__ == "__main__":
    require(os.getenv("RUNNER_ENVIRONMENT") == "github-hosted" and os.getenv("GITHUB_ACTIONS") == "true"
            and os.getenv("GITHUB_REPOSITORY") == "eric2100/UltraVNC", "Disposable GitHub runner required")
    sys.stdout.reconfigure(encoding="utf-8")
    {"prepare": prepare, "observe": lambda: run_viewer(True), "server": receive,
     "viewer": lambda: run_viewer(False)}[sys.argv[1]]()
