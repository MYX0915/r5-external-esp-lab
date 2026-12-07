"""find_matrix_buffer.py -- hunt for the animated bone matrix array.

A matrix3x4_t stores its translation in the fourth column, so tx / ty / tz sit
at +0x0C, +0x1C, +0x2C -- 16 bytes apart, not contiguous. Searching for a
contiguous xyz triple therefore only finds plain Vector3 arrays.

This searches the heap for the translation X, then tests the matrix layout
around each hit:

    addr - 0x0C is the start of the matrix
    [start+0x0C, start+0x1C, start+0x2C] must be (x, y, z)
    the 3x3 part must be near orthonormal
    the next entry starts at start+0x30 with translation nearby
"""

import ctypes
import ctypes.wintypes as wt
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch, send
from shm_entities import open_shm, read_entities

k32 = ctypes.WinDLL("kernel32")
OUT = r"C:\ProgramData\sc_scan32.txt"


def scan32(bits, timeout=150):
    try:
        os.remove(OUT)
    except OSError:
        pass
    t0 = time.time()
    send(f"scan32 0x{bits:08X}\r\n")
    while time.time() - t0 < timeout:
        time.sleep(0.4)
        if os.path.exists(OUT) and os.path.getmtime(OUT) >= t0:
            txt = open(OUT, encoding="utf-8", errors="replace").read()
            if "hits=" in txt:
                return [int(l.split("hit=0x")[1].split()[0], 16)
                        for l in txt.splitlines() if l.startswith("hit=")]
    return []


def ortho_ok(f):
    def dot(a, b):
        return a[0]*b[0] + a[1]*b[1] + a[2]*b[2]
    def nrm(a):
        return dot(a, a) ** 0.5
    r0, r1, r2 = f[0:3], f[4:7], f[8:11]
    if not (0.7 < nrm(r0) < 1.3 and 0.7 < nrm(r1) < 1.3 and 0.7 < nrm(r2) < 1.3):
        return False
    return (abs(dot(r0, r1)) < 0.35 and abs(dot(r0, r2)) < 0.35
            and abs(dot(r1, r2)) < 0.35)


def main():
    h, shm = open_shm()
    if not shm:
        print("shm unavailable")
        return
    try:
        cam, ang, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    print(f"camera ({cam[0]:.3f},{cam[1]:.3f},{cam[2]:.3f})  ents={len(ents)}")

    # use the camera X: in first person the eye sits on the head bone, so the
    # head entry of the bone array must contain this value
    tx = cam[0]
    bits = struct.unpack("<I", struct.pack("<f", tx))[0]
    print(f"\nscan32 for cam.x = {tx:.3f}  bits 0x{bits:08X}")
    hits = scan32(bits)
    print(f"  {len(hits)} hits")

    good = []
    for a in hits:
        blob = read_batch([(a - 0x0C, 0x30)])[0]
        if not blob:
            continue
        f = struct.unpack("<12f", blob)
        # translation is f[3], f[7], f[11]
        if abs(f[3] - tx) > 0.01:
            continue
        if not ortho_ok(f):
            continue
        # does the next entry also look like a matrix with a nearby translation?
        nxt = read_batch([(a - 0x0C + 0x30, 0x30)])[0]
        chain = 0
        if nxt:
            g = struct.unpack("<12f", nxt)
            d = ((g[3]-f[3])**2 + (g[7]-f[7])**2 + (g[11]-f[11])**2) ** 0.5
            if d < 200 and ortho_ok(g):
                chain = 1
        good.append((a - 0x0C, f, chain))
        print(f"  MATRIX at 0x{a-0x0C:X}  t=({f[3]:.1f},{f[7]:.1f},{f[11]:.1f})"
              f"  next_entry_ok={chain}")

    print(f"\nmatrix-shaped hits: {len(good)}")
    if good:
        base, f, chain = max(good, key=lambda x: x[2])
        print(f"\nbest candidate 0x{base:X}  (next entry ok={chain})")
        blob = read_batch([(base, 0x30 * 12)])[0]
        if blob:
            for k in range(12):
                g = struct.unpack_from("<12f", blob, k * 0x30)
                d = ((g[3]-f[3])**2 + (g[7]-f[7])**2 + (g[11]-f[11])**2) ** 0.5
                print(f"  bone[{k:2d}] t=({g[3]:9.1f},{g[7]:9.1f},{g[11]:9.1f})"
                      f"  dist_from_first={d:7.1f}  ortho={ortho_ok(g)}")


if __name__ == "__main__":
    main()
