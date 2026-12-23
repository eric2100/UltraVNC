"""Compile the two PR 443 dispatch cases with stub handlers, without network I/O."""
import hashlib
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

REVISIONS = [
    ("Before", "0437b5fc804c6eb93f8c570a3090710e573c07f8", "474b60a378fb1d78ef9a07566d83d3705cf74a8a", 14),
    ("After", "d410a66ec725605682a27ae4978960cf9092af80", "0670bd27174fc539a00e3f7991706a355ffbbcb3", 0),
]

HARNESS = r"""
#include <cstdio>
constexpr int rfbFileHeader = 1, rfbFileAcceptHeader = 2;
unsigned Swap32IfLE(unsigned value) { return value; } // pre-decoded stub
struct Transfer {
    bool rfbFileHeaderRequested = false;
    bool rfbFileTransferOfferRequested = false;
    int uploads = 0, downloads = 0;
    void ReceiveFiles(unsigned size, unsigned) {
        ++downloads;
        if (size == ~0u) rfbFileHeaderRequested = true;
    }
    void SendFiles(unsigned size, unsigned) {
        ++uploads;
        if (size == ~0u) rfbFileTransferOfferRequested = true;
    }
    void dispatch(int type, bool decline) {
        struct { unsigned size, length; } ft = {decline ? ~0u : 0u, 12u};
        switch (type) {
        // EXTRACTED_CASES
        }
    }
};

int exercise(bool upload, bool refusals) {
    Transfer t;
    bool& pending = upload ? t.rfbFileTransferOfferRequested : t.rfbFileHeaderRequested;
    int& handled = upload ? t.uploads : t.downloads;
    const int type = upload ? rfbFileAcceptHeader : rfbFileHeader;
    t.dispatch(type, false);
    if (t.uploads || t.downloads) return -1;
    pending = true;
    for (int i = 0; i < 10000; ++i) {
        const bool decline = refusals && (i % 37 == 12 || i % 37 == 13);
        t.dispatch(type, decline);
        if (handled != i + 1) return i + 1;
        if ((upload ? t.downloads : t.uploads) != 0) return -2;
        if (!decline) {
            if (pending) return -3;
            pending = true; // normal completion schedules the next file later
        }
    }
    return 0;
}
int main() {
    for (int n = 0; n < 2; ++n) {
        const int control = exercise(n == 0, false);
        const int mixed = exercise(n == 0, true);
        std::printf("%s %s: control=%d, mixed=%d (0=all 10000 handled, positive=first missed reply)\n",
                    "REVISION_LABEL", n ? "download" : "upload", control, mixed);
        if (control != 0 || mixed != EXPECTED_MISS) return 1;
    }
    return 0;
}
"""


def run():
    if len(sys.argv) not in (1, 3):
        raise SystemExit("Usage: python dispatch.py [before.cpp after.cpp]")
    for index, (label, rev, blob, expected) in enumerate(REVISIONS):
        if len(sys.argv) == 3:
            raw = Path(sys.argv[index + 1]).read_bytes()
        else:
            raw = subprocess.check_output(["git", "show", rev + ":vncviewer/FileTransfer.cpp"])
        identity = hashlib.sha1(b"blob %d\0" % len(raw) + raw).hexdigest()
        if identity != blob:
            raise RuntimeError(f"{label}: unexpected source blob {identity}")
        source = raw.decode("utf-8", errors="replace").split("FileTransfer::ProcessFileTransferMsg(void)", 1)[1]
        blocks = []
        for name in ("rfbFileHeader", "rfbFileAcceptHeader"):
            match = re.search(r"(?ms)^\s*case " + name + r":.*?^\s*break;", source)
            if not match:
                raise RuntimeError("Missing dispatch block " + name)
            blocks.append(match.group(0))
        code = HARNESS.replace("// EXTRACTED_CASES", "\n".join(blocks))
        code = code.replace("REVISION_LABEL", label).replace("EXPECTED_MISS", str(expected))
        with tempfile.TemporaryDirectory(prefix="uvnc443-") as tmp:
            folder = Path(tmp)
            (folder / "dispatch.cpp").write_bytes(code.encode("utf-8"))
            if os.name == "nt":
                cmd = ["cl.exe", "/nologo", "/EHsc", "/std:c++17", "/utf-8", "dispatch.cpp"]
                exe = "dispatch.exe"
            else:
                cmd = ["c++", "-std=c++17", "-Wall", "-Wextra", "dispatch.cpp", "-o", "dispatch"]
                exe = "dispatch"
            subprocess.run(cmd, cwd=folder, check=True)
            subprocess.run([str(folder / exe)], cwd=folder, check=True)


if __name__ == "__main__":
    run()
