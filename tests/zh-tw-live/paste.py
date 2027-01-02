"""Live Explorer file paste test. Only for this pair of hosted Windows runners.

The only item invoked in the Viewer menu is the per-session Ctrl+V toggle
(and clipboard enablement if necessary). The paste itself is a keyboard chord.
No transfer button is clicked. No server file is created by this test.
"""
import ctypes as c
from ctypes import wintypes as wt
from hashlib import sha256
import os
from pathlib import Path
import random
import subprocess
import sys
import tempfile
import time

import win32clipboard as clipboard
import win32com.client
import win32con as wc
import win32gui as gui
from pywinauto.keyboard import send_keys
from transfer import (Session, require, wait, summary, windows, read_text, child,
                      ROOT, HOST, PORT, LOCAL, REMOTE, LPATH, RPATH, service_peer)

DEST = ROOT / "paste"
LEGACY = os.environ.get("PASTE_LEGACY") == "1"
CLIPBOARD, TOGGLE, MANUAL = 201, 50993, 50992
user = c.windll.user32
user.GetSystemMenu.argtypes = [wt.HWND, wt.BOOL]
user.GetSystemMenu.restype = wt.HMENU
user.GetSubMenu.argtypes = [wt.HMENU, c.c_int]
user.GetSubMenu.restype = wt.HMENU
user.GetMenuItemCount.argtypes = [wt.HMENU]
user.GetMenuState.argtypes = [wt.HMENU, wt.UINT, wt.UINT]
user.GetMenuState.restype = wt.UINT
user.GetMenuStringW.argtypes = [wt.HMENU, wt.UINT, wt.LPWSTR, c.c_int, wt.UINT]
user.GetClipboardSequenceNumber.restype = wt.DWORD


def signal(name):
    Path("paste-" + name + ".flag").touch(exist_ok=False)


def record(message):
    print(message, flush=True)
    summary("- " + message)


def inventory(directory):
    return {p.relative_to(directory).as_posix() for p in directory.rglob("*")}


def fixture(files_dir=None, folder_dir=None):
    files = {"本機 複製.txt": 117, "binary data.bin": 12 * 1024 * 1024,
             "folder/子檔案.txt": 8193}
    expected = {}
    for name, size in files.items():
        content = random.Random(os.environ["GITHUB_RUN_ID"] + "/paste/" + name).randbytes(size)
        expected[name] = sha256(content).hexdigest()
        if files_dir:
            file = (folder_dir if "/" in name else files_dir) / name
            file.parent.mkdir(exist_ok=True)
            with file.open("xb") as f:
                f.write(content)
    return expected


def target(expected):
    return set(expected) | ({"folder"} if any("/" in k for k in expected) else set())


def verify(path, expected):
    require(inventory(path) == target(expected), "Incorrect paste inventory")
    for name, digest in expected.items():
        file = path / name
        require(file.is_file() and not file.is_symlink(), "Not a file " + name)
        actual = sha256(file.read_bytes()).hexdigest()
        require(actual == digest, "SHA-256 mismatch " + name)
        record(f"SHA-256 MATCH {file} {actual}")


def foreground(hwnd):
    if gui.IsIconic(hwnd):
        gui.ShowWindow(hwnd, wc.SW_RESTORE)
    if gui.GetForegroundWindow() != hwnd:
        try:
            gui.SetForegroundWindow(hwnd)
        except Exception:
            return False
    return gui.GetForegroundWindow() == hwnd


def explorer(path):
    shell = win32com.client.Dispatch("Shell.Application")
    subprocess.Popen(["explorer.exe", str(path)])

    def locate():
        for item in shell.Windows():
            try:
                if Path(item.Document.Folder.Self.Path).resolve() != path.resolve():
                    continue
                hwnd = item.HWND
                if gui.GetClassName(hwnd) in ("CabinetWClass", "ExploreWClass") and foreground(hwnd):
                    return hwnd, item
            except Exception:
                continue

    hwnd, window = wait("Explorer could not show the paste target", locate, 45)
    return shell, window, hwnd


def server():
    DEST.mkdir(parents=True)
    shell, window, hwnd = explorer(DEST)
    try:
        require(gui.GetForegroundWindow() == hwnd and not any(DEST.iterdir()), "Expected empty Explorer")
        record(f"Foreground Explorer {DEST}, HWND {hwnd}, URL {window.LocationURL}")
        signal("ready")
        finish = time.monotonic() + 175
        active = True
        last = set()
        expected = fixture()
        while time.monotonic() < finish:
            if active and gui.GetForegroundWindow() != hwnd:
                active = False
                print("Explorer lost foreground, now", gui.GetForegroundWindow())
            current = inventory(DEST)
            if current != last:
                print("Received so far", sorted(current))
                last = current
            files_only = {k:v for k,v in expected.items() if "/" not in k}
            if current == target(files_only) and not Path("paste-files.flag").exists():
                if any((DEST / k).stat().st_size != n for k, n in (("本機 複製.txt", 117), ("binary data.bin", 12 * 1024 * 1024))):
                    time.sleep(.12)
                    continue
                time.sleep(0.4)
                verify(DEST, files_only)
                record("PASS files pasted to foreground Explorer. Now waiting for folder.")
                signal("files")
            if current == target(expected):
                time.sleep(0.65)
                verify(DEST, expected)
                record(f"PASS Ctrl+V copied two files and one folder to {DEST}. WinVNC peer {service_peer()}")
                signal("received")
                return
            if LEGACY and Path("paste-fallback.flag").is_file():
                time.sleep(2)
                require(not any(DEST.iterdir()), "Unexpected upload on legacy fallback")
                record("PASS legacy fallback — empty target confirmed")
                signal("received")
                return
            time.sleep(0.12)
        raise TimeoutError(f"Paste target incomplete, observed {sorted(last)}")
    finally:
        if gui.IsWindow(hwnd):
            gui.PostMessage(hwnd, wc.WM_CLOSE, 0, 0)


def menu(main):
    root = user.GetSystemMenu(main, False)
    require(root, "Viewer has no system menu")
    for index in range(user.GetMenuItemCount(root)):
        popup = user.GetSubMenu(root, index)
        if popup and user.GetMenuState(popup, TOGGLE, 0) != 0xffffffff:
            break
    else:
        raise RuntimeError("Missing Ctrl+V file paste menu item")

    def state(command):
        gui.SendMessage(main, wc.WM_INITMENUPOPUP, popup, index)
        flags = user.GetMenuState(popup, command, 0)
        require(flags != 0xffffffff, f"Menu item {command} missing")
        return flags

    def enable(command):
        label = c.create_unicode_buffer(256)
        user.GetMenuStringW(popup, command, label, len(label), 0)
        wait("Menu disabled " + label.value, lambda: not state(command) & 3, 15)
        before = bool(state(command) & wc.MF_CHECKED)
        if not before:
            # Invoke this exact native system-menu item; never the manual Paste command.
            gui.SendMessage(main, wc.WM_SYSCOMMAND, command, 0)
        require(state(command) & wc.MF_CHECKED, f"Menu not checked {command}")
        record(f"Viewer menu '{label.value}' (ID {command}), checked {before} -> True")

    enable(CLIPBOARD)
    enable(TOGGLE)
    return state



def copy_items(source, held):
    # Do not ask for clipboard data before the Viewer does. Explorer's
    # delayed format rendering may legitimately change the sequence number.
    shell, window, hwnd = explorer(source)
    held.append((shell, window, hwnd))
    wanted = set(source.iterdir())
    def matching(selected=False):
        try:
            shell_items = window.Document.SelectedItems() if selected else window.Document.Folder.Items()
            return {Path(shell_items.Item(i).Path) for i in range(shell_items.Count)} == wanted
        except Exception:
            return False
    wait("Source Explorer listing is not ready", matching, 12)
    time.sleep(.4)
    require(gui.GetForegroundWindow() == hwnd, "Source Explorer lost foreground")
    send_keys("^a", vk_packet=False, pause=.06)
    wait("Source Explorer selection does not match test files", lambda: matching(True), 10)
    require(gui.GetForegroundWindow() == hwnd, "Selection moved away from Explorer")
    before = user.GetClipboardSequenceNumber()
    send_keys("^c", vk_packet=False, pause=.06)
    wait("Explorer did not offer CF_HDROP", lambda:
         before != user.GetClipboardSequenceNumber() and clipboard.IsClipboardFormatAvailable(wc.CF_HDROP), 10)
    sequence = user.GetClipboardSequenceNumber()
    record(f"Explorer Ctrl+C, {len(wanted)} item(s), clipboard sequence {before} -> {sequence}")
    gui.ShowWindow(hwnd, wc.SW_MINIMIZE)
    return sequence


def paste(session, main, state, source, phase, held):
    import win32api
    displays = [win32api.GetMonitorInfo(m[0]) for m in win32api.EnumDisplayMonitors()]
    print("Displays", displays)
    target_screen = next((d for d in displays if not d["Flags"] & 1), displays[0])
    x,y,r,b = target_screen["Work"]
    gui.ShowWindow(main, wc.SW_RESTORE)
    gui.MoveWindow(main,x+10,y+10,min(850,r-x-20),min(620,b-y-20),True)
    time.sleep(.4)
    samples=set()
    placement=True
    sequence = copy_items(source, held)
    wait("Cannot foreground Viewer", lambda: foreground(main), 10, session.check)
    require(state(TOGGLE) & wc.MF_CHECKED and not state(MANUAL) & 3, "Viewer clipboard not ready")
    require(gui.GetForegroundWindow() == main, "Viewer does not own the keyboard")
    print(f"{phase}: sequence after copy {sequence}, before Ctrl+V {user.GetClipboardSequenceNumber()}")
    # Real Ctrl+V in the actual Viewer. No WM_SYSCOMMAND paste, no upload API.
    send_keys("^v", vk_packet=False, pause=.05)
    if phase == "files":
        signal("sent")
    ack = Path("paste-files.flag" if phase == "files" else "paste-confirmed.flag")
    start = time.monotonic()
    shown = False
    done_since = None
    next_report = 0
    while True:
        session.check()
        active = False
        for h in windows(session.viewer.pid):
            if not gui.IsWindow(h):
                continue
            if child(h, LOCAL) and child(h, REMOTE):
                active = True
                if gui.IsWindowVisible(h):
                    count = gui.SendMessage(child(h, LOCAL), 0x1032, 0, 0)
                    print(f"Visible transfer window, selection {count}, source={read_text(child(h, LPATH))}, "
                          f"target={read_text(child(h, RPATH))}, status={read_text(child(h, 1036))}, "
                          f"sequence {sequence} -> {user.GetClipboardSequenceNumber()}")
                    if LEGACY and phase == "files" and count == len(list(source.iterdir())):
                        signal("fallback")
                        wait("No legacy result", Path("paste-confirmed.flag").exists, 20, session.check)
                        record("PASS manual fallback, both files selected, no automatic upload")
                        return False
                    raise RuntimeError("Direct paste unexpectedly opened the full transfer window")
            elif gui.IsWindowVisible(h) and gui.GetClassName(h).lower() == "static" and child(h, 1):
                active = True
                rect=gui.GetWindowRect(h)
                master=gui.GetWindowRect(main)
                placement &= (x<=rect[0]<rect[2]<=r and y<=rect[1]<rect[3]<=b and
                              x<=(master[0]+master[2])//2<r and y<=(master[1]+master[3])//2<b)
                pos=gui.SendMessage(child(h,1),0x408,0,0)
                if pos not in samples:
                    print("Panel",rect,"Viewer",master,"work",target_screen["Work"],"progress",pos)
                    samples.add(pos)
                if not shown:
                    shown = True
                    print(f"{phase}: compact transfer progress visible")
        now = time.monotonic()
        if ack.exists() and not active:
            if done_since is None:
                done_since = now
            if now - done_since > 0.8:
                break
        else:
            done_since = None
        if now >= next_report:
            print(f"{phase}: waiting {now-start:.1f}s, active={active}, result={ack.exists()}, "
                  f"clipboard sequence={user.GetClipboardSequenceNumber()}")
            next_report = now + 8
        if now - start > 65:
            raise TimeoutError(f"Ctrl+V {phase} not completed, server ack={ack.exists()}, progress seen={shown}")
        time.sleep(.05)
    session.check()
    require(session.stamp() == session.started, "RFB connection changed")
    record(f"PASS Ctrl+V {phase}, no full transfer window, compact panel observed={shown}, "
           f"server acknowledged, original TCP ticks={session.started}")
    if phase=="files":
        global panel_ok
        panel_ok = (len(displays)>=2 and not target_screen["Flags"] & 1 and placement and len(samples)>=2)
        print("Secondary monitor placement and changing progress:",panel_ok)
    return True


def viewer():
    exe = Path(os.environ["VIEWER_EXE"]).resolve(strict=True)
    require(exe == Path(r"C:\UVNCTest\viewer\vncviewer.exe"), "Unexpected Viewer path")
    pwd = os.environ["UVNC_TEST_PASSWORD"]
    require(len(pwd) == 8 and pwd.isalnum(), "Missing ephemeral test password")
    print("::add-mask::" + pwd)
    viewer = subprocess.Popen([exe, "-nostatus", "-autoacceptnodsm", "-prefervncauth",
                               "-reconnectcounter", "0", "-autoreconnect", "0",
                               "-password", pwd, f"{HOST}::{PORT}"], cwd=exe.parent)
    session = None
    held = []
    with tempfile.TemporaryDirectory(dir=os.environ["RUNNER_TEMP"], prefix="UVPaste-") as temp:
        try:
            session = Session(viewer)
            main = session.desktop()
            state = menu(main)
            time.sleep(3)
            for fmt,data,flag in [(13,TEXT,'paste-files.flag'),(17,DIB,'paste-confirmed.flag')]:
                wait("Focus Viewer",lambda: foreground(main),10,session.check)
                clipboard.OpenClipboard(main)
                try:
                    clipboard.EmptyClipboard()
                    clipboard.SetClipboardData(fmt,data)
                finally: clipboard.CloseClipboard()
                require(gui.GetForegroundWindow()==main,"Viewer lost focus")
                send_keys("^v",vk_packet=False,pause=.05)
                record(f"Sent Ctrl+V format {fmt}")
                wait("Remote paste timeout",lambda: Path(flag).exists(),50,session.check)
                time.sleep(1)
            session.check()
        except Exception:
            for h in windows(viewer.pid):
                if gui.IsWindowVisible(h):
                    print("Visible test window", gui.GetClassName(h), gui.GetWindowText(h)[:140])
            raise
        finally:
            if session:
                session.done.set()
                session.thread.join(3)
            if viewer.poll() is None:
                viewer.terminate()
                viewer.wait(timeout=10)
            for _, _, hwnd in held:
                if gui.IsWindow(hwnd):
                    gui.PostMessage(hwnd, wc.WM_CLOSE, 0, 0)
            time.sleep(.4)


import struct
TEXT="繁體中文 測試\r\n第二行 🚍🌏"
pixels=random.Random(812).randbytes(96*64*4)
DIB=struct.pack('<IiiHHIIiiII',124,96,64,1,32,3,len(pixels),0,0,0,0)+struct.pack('<IIIII',0xff0000,0xff00,255,0xff000000,0x73524742)+bytes(64)+pixels

def server():
    received=[]
    def handler(h,m,w,l):
        if m==wc.WM_CHAR and w==22:
            try:
                fmt=13 if not received else 17
                clipboard.OpenClipboard(h)
                try: data=clipboard.GetClipboardData(fmt)
                finally: clipboard.CloseClipboard()
                received.append(data)
            except Exception as e: received.append(str(e))
            return 0
        return gui.DefWindowProc(h,m,w,l)
    cls=gui.WNDCLASS()
    cls.lpszClassName="PasteTest"
    cls.lpfnWndProc=handler
    cls.hInstance=gui.GetModuleHandle(None)
    atom=gui.RegisterClass(cls)
    h=gui.CreateWindowEx(wc.WS_EX_TOPMOST,atom,"Remote paste test",wc.WS_OVERLAPPEDWINDOW|wc.WS_VISIBLE,30,30,500,300,0,0,cls.hInstance,None)
    clipboard.OpenClipboard(h)
    clipboard.EmptyClipboard()
    clipboard.CloseClipboard()
    Path("paste-ready.flag").touch()
    for i,(wanted,flag) in enumerate([(TEXT,"paste-files.flag"),(DIB,"paste-received.flag")]):
        end=time.monotonic()+110
        while len(received)<=i and time.monotonic()<end:
            foreground(h)
            gui.PumpWaitingMessages()
            time.sleep(.01)
        require(len(received)>i,"No Ctrl+V at target")
        got=received[i]
        record(f"Remote paste {i} type={type(got)} length={len(got)}")
        require(got==wanted,"Remote mismatch "+repr(got[:80]))
        record("PASS "+("Traditional Chinese CRLF emoji" if not i else "DIBV5 SHA256 "+sha256(got).hexdigest()))
        Path(flag).touch()

if __name__ == "__main__":
    require(os.getenv("RUNNER_ENVIRONMENT") == "github-hosted" and os.getenv("GITHUB_ACTIONS") == "true"
            and os.getenv("GITHUB_REPOSITORY") == "eric2100/UltraVNC" and HOST == "127.0.0.1"
            and PORT == 5900 and sys.argv[1] == os.environ["LAB_ROLE"], "Disposable release lab only")
    sys.stdout.reconfigure(encoding="utf-8")
    {"server": server, "viewer": viewer}[sys.argv[1]]()
