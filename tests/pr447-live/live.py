"""Keep the reference manifest byte-exact. Run the unmodified Viewer and Server on an ephemeral GitHub-hosted Windows VM."""
import csv
import ctypes
import hashlib
import json
import os
from pathlib import Path
import secrets
import string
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

ROOT = Path(__file__).resolve().parents[2]
BIN = ROOT / "lab-bin"
KIT = ROOT / "tests" / "pr443"
HOST = "127.0.0.1"
PORT = 15943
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


def wait(label, check, seconds=35, guard=None):
    limit = now() + seconds
    while now() < limit:
        if guard:
            guard()
        result = check()
        if result:
            return result
        time.sleep(0.15)
    raise TimeoutError(label)


def kit(mode, path, *args):
    rc = subprocess.run(["pwsh.exe", "-NoProfile", "-NonInteractive", "-File",
                         str(KIT / "UVNC443.ps1"), mode, str(path), *args], timeout=120)
    require(rc.returncode == 0, f"PowerShell {mode} exited {rc.returncode}")


def listener(server):
    require(server.poll() is None, "WinVNC exited during startup")
    sockets = [s for s in psutil.net_connections('tcp') if s.pid == server.pid and s.status == 'LISTEN']
    require(all(s.laddr.ip in (HOST, '::1') for s in sockets), "Non-loopback listener")
    return any(s.laddr == (HOST, PORT) for s in sockets)


def connections(viewer, server):
    sockets = [s for s in psutil.net_connections("tcp4") if s.status == 'ESTABLISHED']
    return sorted(s.laddr.port for s in sockets if s.pid == viewer.pid and s.raddr == (HOST, PORT)
                  and s.laddr.ip == HOST and any(t.pid == server.pid and t.laddr == s.raddr
                                                and t.raddr == s.laddr for t in sockets))


class Session:
    def __init__(self, viewer, server):
        self.viewer = viewer
        self.server = server
        self.ports = wait("no direct Viewer to Server socket", lambda: connections(viewer, server))
        require(len(self.ports) == 1, "unexpected parallel connections")
        self.done = threading.Event()
        self.failure = None
        self.samples = 0
        self.dialog = None
        self.thread = threading.Thread(target=self.monitor, daemon=True)
        self.thread.start()
        print(f"Connected Viewer pid={viewer.pid} {HOST}:{self.ports[0]} to Server pid={server.pid} {HOST}:{PORT}")

    def monitor(self):
        try:
            while not self.done.wait(0.2):
                current = connections(self.viewer, self.server)
                self.samples += 1
                if current != self.ports:
                    self.failure = f"Connection absent or changed: initial={self.ports} current={current}"
                    print(self.failure)
                    return
        except Exception as exc:
            self.failure = f"Socket monitor failed: {exc}"

    def check(self):
        require(self.failure is None, self.failure)
        require(self.viewer.poll() is None and self.server.poll() is None, "Viewer or Server terminated")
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

    def open(self, flat):
        self.started = self.stamp()
        main = wait("Viewer main window", lambda: next((h for h in windows(self.viewer.pid)
                    if gui.GetClassName(h) == "VNCMDI_Window" and gui.IsWindowVisible(h)), None), guard=self.check)
        time.sleep(3)
        import win32clipboard as cb, struct
        paths = "\0".join(str(f) for f in sorted(flat.iterdir())) + "\0\0"
        cb.OpenClipboard()
        try:
            cb.EmptyClipboard()
            cb.SetClipboardData(15, struct.pack("<IiiII",20,0,0,0,1)+paths.encode("utf-16le"))
        finally:
            cb.CloseClipboard()
        gui.PostMessage(main, 0x112, 50992, 0)  # Paste files menu
        self.dialog = wait("File Transfer dialog", lambda: next((h for h in windows(self.viewer.pid)
                           if child(h, LOCAL) and child(h, REMOTE)), None), guard=self.check)
        time.sleep(2)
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

    def transfer(self, label, local, remote, names, upload, probe=False):
        self.check()
        src, dest = (local, remote) if upload else (remote, local)
        require(not any(dest.iterdir()), f"Destination not empty: {dest}")
        if label == "Upload-1":
            wait("Paste did not select 1024 files",lambda: gui.SendMessage(self.ctrl(LOCAL),0x1032,0,0)==1024, 30, self.check)
            require(read_text(self.ctrl(LPATH)).lower().rstrip("\\")==str(local).lower(),"Wrong source")
            print("PASS Paste menu selected 1024 clipboard files")
        else:
            self.navigate(LOCAL, local, len(list(local.iterdir())))
        self.navigate(REMOTE, remote, len(list(remote.iterdir())))
        if label != "Upload-1": self.select(LOCAL if upload else REMOTE, names)
        code = SEND if upload else GET
        button = self.ctrl(code)
        wait("Transfer button not ready", lambda: gui.IsWindowEnabled(button), 12, self.check)
        require(not any(dest.iterdir()), "Destination changed before transfer")
        started = now()
        last_change = started
        last_log = 0
        last_state = None
        print(f"{label}: one click, {len(names)} files, {src} -> {dest}")
        gui.PostMessage(button, 0xF5, 0, 0)  # BM_CLICK
        while True:
            self.check()
            completed = set()
            partial = 0
            with os.scandir(dest) as entries:
                for entry in entries:
                    if entry.name in names:
                        completed.add(entry.name)
                    elif entry.name.startswith("!UVNCPFT-"):
                        try:
                            partial += entry.stat().st_size
                        except FileNotFoundError:
                            pass
            state = (len(completed), partial)
            if state != last_state:
                last_state, last_change = state, now()
            if now() - last_log > 15 or completed == names:
                print(f"{label} {now()-started:.1f}s complete={len(completed)}/{len(names)} partial_bytes={partial}")
                last_log = now()
            if completed == names:
                break
            if now() - last_change > 90 or now() - started > 600:
                raise TimeoutError(f"{label}: stalled, missing {sorted(names - completed)[:4]}")
            time.sleep(.35)
        elapsed = now() - started
        time.sleep(2)
        self.check()
        report = dest.parent / (label + ".json")
        kit("Verify", dest, "-Case", "Probe" if probe else "Flat", "-OutFile", str(report))
        evidence = json.loads(report.read_text(encoding="utf-8-sig"))
        require(evidence["Status"] == "MATCH" and evidence["MatchedFiles"] == len(names)
                and evidence["ActualBytes"] == (1048576 if probe else 94371840), "Unexpected result")
        self.check()
        require(self.stamp() == self.started, "TCP connection replaced")
        print(f"VERIFIED {label}: {evidence['MatchedFiles']} files, {evidence['ActualBytes']} bytes, "
              f"SHA256 MATCH, elapsed={elapsed:.2f}s, original TCP creation ticks={self.started}, samples={self.samples}")
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as out:
            out.write(f"| {label} | {len(names)} | {evidence['ActualBytes']} | MATCH | {elapsed:.2f} | {self.started} |\n")


def exercise(base):
    with (KIT / "Manifest.csv").open(encoding="utf-8-sig") as stream:
        names = {r["Path"][5:] for r in csv.DictReader(stream) if r["Path"].startswith("Flat/")}
    require(len(names) == 1024, "Unexpected inventory")
    kit("New", base / "Payload")
    flat = base / "Payload" / "Flat"
    remote = base / "Server"
    remote.mkdir()
    config = Path(os.environ["PROGRAMDATA"]) / "UltraVNC" / "ultravnc.ini"
    config.parent.mkdir(exist_ok=True)
    with config.open("x", encoding="ascii") as ini:
        ini.write(f"""[admin]
LoopbackOnly=1
AllowLoopback=1
AllowLoopbackWithoutAuth=0
AuthRequired=1
Secure=0
MSLogonRequired=0
UseDSMPlugin=0
EnableVeNCryptTLS=0
VeNCryptAllowLegacyAuth=1
UseIpv6=0
HTTPConnect=0
SocketConnect=1
AutoPortSelect=0
PortNumber={PORT}
QuerySetting=2
InputsEnabled=1
FileTransferEnabled=1
FileTransferRoot={remote}
FileTransferTimeout=120
DisableTrayIcon=1
[poll]
PollFullScreen=1
EnableHook=0
EnableDriver=0
autocapt=0
MaxFPS=5
""")
    pwd = "".join(secrets.choice(string.ascii_letters + string.digits) for _ in range(8))
    print("::add-mask::" + pwd)
    processes = []
    session = None
    try:
        require(subprocess.run([BIN / "createpassword.exe", pwd], cwd=BIN, timeout=20).returncode == 0,
                "Credential setup failed")
        require("passwd=" in config.read_text("ascii").lower(), "Missing test credential")
        server = subprocess.Popen([BIN / "winvnc.exe", "-config", config, "-run"], cwd=BIN)
        processes.append(server)
        wait("Server listener not ready", lambda: listener(server), 45)
        print("WinVNC local-only TCP listener ready")
        viewer = subprocess.Popen([BIN / "vncviewer.exe", "-nostatus", 
                                   "-autoacceptnodsm", "-prefervncauth", "-reconnectcounter", "0",
                                   "-autoreconnect", "0", "-password", pwd, f"{HOST}::{PORT}"], cwd=BIN)
        processes.append(viewer)
        session = Session(viewer, server)
        session.open(flat)
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as out:
            out.write("### PR 447 direct Windows loopback, one Viewer and one Server\n\n"
                      "|Direction|Files|Bytes|SHA-256|Seconds|TCP creation ticks|\n|---|---:|---:|---|---:|---:|\n")
        for n in range(1, 2):
            received = remote / f"up{n}"
            downloaded = base / f"down{n}"
            received.mkdir()
            downloaded.mkdir()
            session.transfer(f"Upload-{n}", flat, received, names, True)
            session.transfer(f"Download-{n}", downloaded, received, names, False)
        follow_up = remote / "probe"
        follow_down = base / "probe"
        follow_up.mkdir()
        follow_down.mkdir()
        probe = {"0001-data.bin"}
        session.transfer("Probe-up", flat, follow_up, probe, True, True)
        session.transfer("Probe-down", follow_down, follow_up, probe, False, True)
        kit("Verify", flat, "-Case", "Flat")
        session.check()
        require(session.stamp() == session.started and session.samples > 1, "Connection not stable")
        print(f"PASS same TCP connection through all batches and probes, {session.samples} samples")
    except Exception:
        if session and session.dialog and gui.IsWindow(session.dialog):
            for code in (LPATH, RPATH, 1072, 1073, 1075, 1036):
                h = child(session.dialog, code)
                if h and not user.IsHungAppWindow(h):
                    print(f"Control {code}: {read_text(h)[:200]}")
        for proc in processes:
            for h in windows(proc.pid):
                if gui.IsWindowVisible(h):
                    print("Visible test window", proc.pid, gui.GetClassName(h), gui.GetWindowText(h)[:120])
        raise
    finally:
        if session:
            session.done.set()
            session.thread.join(3)
        for proc in reversed(processes):
            if proc.poll() is None:
                proc.terminate()
                proc.wait(timeout=10)
        config.unlink(missing_ok=True)


if __name__ == "__main__":
    require(os.getenv("RUNNER_ENVIRONMENT") == "github-hosted" and os.getenv("GITHUB_ACTIONS") == "true"
            and os.getenv("GITHUB_REPOSITORY") == "eric2100/UltraVNC", "Disposable GitHub runner required")
    with tempfile.TemporaryDirectory(dir=os.environ["RUNNER_TEMP"], prefix="U443-") as directory:
        exercise(Path(directory))
