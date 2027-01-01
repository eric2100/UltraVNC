"""Linux feasibility test: X509-Plain credential phase only.
Run python3 tests/argon2id_tls_probe.py with libsodium and openssl.
No RFB negotiation, real credentials, external listeners or installed VNC service.
"""
import ctypes as c
from ctypes.util import find_library
from pathlib import Path
import secrets
import socket
import ssl
import struct
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor

lib = c.CDLL(find_library("sodium") or "libsodium.so.23")
if lib.sodium_init() < 0 or not __debug__:
    raise RuntimeError("Requires initialized libsodium and active assertions")
lib.crypto_pwhash_str_alg.argtypes = [c.c_char_p, c.c_char_p, c.c_ulonglong,
                                     c.c_ulonglong, c.c_size_t, c.c_int]
lib.crypto_pwhash_str_verify.argtypes = [c.c_char_p, c.c_char_p, c.c_ulonglong]


def enroll(password):
    out = c.create_string_buffer(lib.crypto_pwhash_strbytes())
    if lib.crypto_pwhash_str_alg(out, password, len(password), 3, 64 << 20,
                                 lib.crypto_pwhash_alg_argon2id13()) != 0:
        raise RuntimeError("Enrollment failed")
    assert out.value.startswith(b"$argon2id$")
    return out.value


def exact(stream, count):
    data = bytearray()
    while len(data) < count:
        part = stream.recv(count - len(data))
        if not part:
            raise EOFError
        data.extend(part)
    return bytes(data)


def server(ctx, sock, records):
    with ctx.wrap_socket(sock, server_side=True) as stream:
        u, p = struct.unpack("!II", exact(stream, 8))
        if not (0 < u <= 128 and 0 < p <= 1024):
            return "deny"
        user, password = exact(stream, u), exact(stream, p)
        if b"\0" in user + password:
            return "deny"
        # Use a dummy verifier for unknown accounts.
        role, stored = records.get(user, ("deny", records[b"observer"][1]))
        if not stored.startswith(b"$argon2id$"):
            return "deny"
        if lib.crypto_pwhash_str_verify(stored, password, p) != 0:
            return "deny"
        return role


def main():
    with tempfile.TemporaryDirectory() as tmp, ThreadPoolExecutor(1) as pool:
        crt, key = (str(Path(tmp) / name) for name in ("cert.pem", "key.pem"))
        subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048",
                        "-nodes", "-days", "1", "-subj", "/CN=localhost",
                        "-addext", "subjectAltName=DNS:localhost", "-keyout",
                        key, "-out", crt], check=True, stderr=subprocess.PIPE)
        srv = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        srv.load_cert_chain(crt, key)
        cli = ssl.create_default_context(cafile=crt)
        first, second = [secrets.token_hex(20).encode() for _ in range(2)]
        records = {b"operator": ("control", enroll(first)),
                   b"observer": ("view", enroll(second))}
        assert enroll(first) != records[b"operator"][1]
        for user, password, expected in [
                (b"operator", first, "control"), (b"observer", second, "view"),
                (b"operator", second, "deny"), (b"unknown", first, "deny"),
                (b"operator", b"", "deny"), (b"", first, "deny")]:
            left, right = socket.socketpair()
            left.settimeout(10)
            right.settimeout(10)
            future = pool.submit(server, srv, left, records)
            with cli.wrap_socket(right, server_hostname="localhost") as stream:
                stream.sendall(struct.pack("!II", len(user), len(password)) + user + password)
                assert future.result(timeout=10) == expected
        print("PASS certificate-verified TLS, independent salts, 6 role and credential cases")


if __name__ == "__main__":
    main()
