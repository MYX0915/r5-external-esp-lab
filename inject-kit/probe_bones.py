"""probe_bones.py -- read game memory through the mdump driver's rdm interface.

The PowerShell helper returned stale results because it read the response file
before the driver rewrote it. This version waits for the file to be rewritten
after the request is sent, and batches up to 128 segments per round trip.
"""

import os
import struct
import time

REQ_TMP = r"C:\ProgramData\sc_req.tmp"
REQ = r"C:\ProgramData\sc_req.txt"
RD = r"C:\ProgramData\sc_rd.bin"
MAGIC = 0x31304452          # 'RD01'


def send(cmd):
    """write the request and move it into place.

    Both steps can hit PermissionError when the driver (or another feeder) is
    holding the temp file, so the whole sequence is retried with a short backoff
    instead of killing the caller.
    """
    last = None
    for _ in range(60):
        try:
            with open(REQ_TMP, "w", encoding="ascii", newline="") as f:
                f.write(cmd)
            os.replace(REQ_TMP, REQ)
            return
        except (PermissionError, FileNotFoundError) as ex:
            last = ex
            time.sleep(0.01)
    raise last if last else OSError("send failed")


def read_batch(ops, timeout=6.0, tries=3):
    """ops: list of (addr, len). Returns list of bytes or None per op."""
    for _ in range(tries):
        try:
            os.remove(RD)
        except OSError:
            pass
        t0 = time.time()
        parts = [f"rdm {len(ops)}"]
        for a, l in ops:
            parts.append(f"{a:X} {l}")
        send(" ".join(parts) + "\r\n")

        deadline = t0 + timeout
        while time.time() < deadline:
            time.sleep(0.006)
            if not os.path.exists(RD):
                continue
            try:
                if os.path.getmtime(RD) < t0:
                    continue
                data = open(RD, "rb").read()
            except OSError:
                continue
            if len(data) < 8:
                continue
            magic, n = struct.unpack_from("<II", data, 0)
            if magic != MAGIC or n != len(ops):
                continue
            out = []
            pos = 8
            ok = True
            for _i in range(n):
                if pos + 4 > len(data):
                    ok = False
                    break
                seg = struct.unpack_from("<I", data, pos)[0]
                pos += 4
                if seg == 0 or pos + seg > len(data):
                    out.append(None)
                    pos += seg
                    continue
                out.append(data[pos:pos + seg])
                pos += seg
            if ok:
                return out
    return [None] * len(ops)


def main():
    import sys
    lp = int(sys.argv[1], 16) if len(sys.argv) > 1 else 0x1886DDBE0
    span = 0x3000

    print(f"entity 0x{lp:X}")
    r = read_batch([(lp, span)])[0]
    if not r:
        print("  entity read failed")
        return
    print(f"  read {len(r)} bytes")

    cands = []
    for i in range(0, len(r) - 7, 8):
        p = struct.unpack_from("<Q", r, i)[0]
        if 0x10000 < p < 0x7FFFFFFFFFFF and p % 8 == 0:
            cands.append((i, p))
    print(f"  pointer candidates: {len(cands)}")

    hits = []
    B = 100
    for start in range(0, len(cands), B):
        batch = cands[start:start + B]
        res = read_batch([(p, 4) for _, p in batch])
        for (off, ptr), blob in zip(batch, res):
            if not blob or len(blob) < 4:
                continue
            m = struct.unpack_from("<I", blob, 0)[0]
            if m == 0x54534448:
                hits.append((off, ptr, "IDST"))
        print(f"    probed {min(start + B, len(cands))}/{len(cands)}", end="\r")
    print()

    print(f"\n== pointers to IDST: {len(hits)} ==")
    for off, ptr, tag in hits:
        print(f"  entity+0x{off:04X} -> 0x{ptr:X}  {tag}")

    # also show what 0xFD0 / 0xDD0 hold right now
    extra = read_batch([(lp + 0xDD0, 8), (lp + 0xFD0, 8), (lp + 0x1000, 8)])
    for off, blob in zip((0xDD0, 0xFD0, 0x1000), extra):
        if blob:
            print(f"  entity+0x{off:04X} = 0x{struct.unpack_from('<Q', blob)[0]:X}")


if __name__ == "__main__":
    main()
