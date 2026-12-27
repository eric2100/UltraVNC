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
import struct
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
    files = {"本機 複製.txt": 117, "binary data.bin": 2 * 1024 * 1024,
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
                if Path(item.Document.Folder.Self.Path) != path:
                    continue
                hwnd = item.HWND
                if gui.GetClassName(hwnd) in ("CabinetWClass", "ExploreWClass") and foreground(hwnd):
                    return hwnd, item
            except Exception:
                continue

    hwnd, window = wait("Explorer could not show the paste target", locate, 45)
    return shell, window, hwnd


def server():
    DEST.mkdir()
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


def clipboard_copy(source):
    paths = [str(item) for item in sorted(source.iterdir())]
    require(len(paths) in (1, 2), "Unexpected source items")
    payload = ("\0".join(paths) + "\0\0").encode("utf-16le")
    def acquire():
        try:
            clipboard.OpenClipboard()
            return True
        except Exception:
            return False
    wait("Cannot acquire clipboard on test runner", acquire, 10)
    try:
        clipboard.EmptyClipboard()
        clipboard.SetClipboardData(wc.CF_HDROP, struct.pack("<IiiII", 20, 0, 0, 0, 1) + payload)
        effect = clipboard.RegisterClipboardFormat("Preferred DropEffect")
        clipboard.SetClipboardData(effect, struct.pack("<I", 1))
        require(sorted(clipboard.GetClipboardData(wc.CF_HDROP)) == sorted(paths), "Incorrect CF_HDROP inventory")
    finally:
        clipboard.CloseClipboard()
    return user.GetClipboardSequenceNumber()

def copy_items(source, held):
    # Do not ask for clipboard data before the Viewer does. Explorer's
    # delayed format rendering may legitimately change the sequence number.
    try:
        shell, window, hwnd = explorer(source)
    except Exception as exc:
        record(f"Source Explorer unavailable ({type(exc).__name__}), using explicit CF_HDROP COPY")
        return clipboard_copy(source)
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
            files_dir, folder_dir = Path(temp) / "files", Path(temp) / "folders"
            files_dir.mkdir()
            folder_dir.mkdir()
            expected = fixture(files_dir, folder_dir)
            if paste(session, main, state, files_dir, "files", held):
                paste(session, main, state, folder_dir, "folder", held)
            verify(files_dir, {k:v for k,v in expected.items() if "/" not in k})
            verify(folder_dir, {k:v for k,v in expected.items() if "/" in k})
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


if __name__ == "__main__":
    require(os.getenv("RUNNER_ENVIRONMENT") == "github-hosted" and os.getenv("GITHUB_ACTIONS") == "true"
            and os.getenv("GITHUB_REPOSITORY") == "eric2100/UltraVNC" and HOST == "127.0.0.1"
            and PORT == 5900 and sys.argv[1] == os.environ["LAB_ROLE"], "Disposable release lab only")
    sys.stdout.reconfigure(encoding="utf-8")
    {"server": server, "viewer": viewer}[sys.argv[1]]()
