"""array_diff.py -- are the humanoid candidates live per-entity buffers or one
shared static bind pose?

If the three n=68/69 arrays are byte-identical they are bind pose; if they
differ in their rotation blocks the arrays are per-entity and already carry
each entity's own orientation, which decides whether any yaw rotation is
needed at all.
"""

import ctypes
import hashlib
import struct
import sys

import numpy as np

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

k32 = ctypes.WinDLL("kernel32")
STEPS = 0x30
ADDRS = [0x29685440, 0x297E7CF0, 0x299BC520]


def mats(addr, n=100):
    blob = read_batch([(addr, STEPS * n)])[0]
    out = []
    for k in range(len(blob) // STEPS):
        f = struct.unpack_from("<12f", blob, k * STEPS)
        r0 = np.array(f[0:3])
        if not (0.85 < np.linalg.norm(r0) < 1.15):
            break
        out.append(f)
    return out


def main():
    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    yaws = {}
    for e in ents:
        if not e["name"].startswith("npc"):
            continue
        q = read_batch([(e["inst"] + 0x390, 12)])[0]
        if q:
            yaws[e["inst"]] = struct.unpack("<3f", q)[1]
    print("dummy yaws:", {hex(k): round(v, 1) for k, v in yaws.items()})

    data = {}
    for a in ADDRS:
        m = mats(a)
        blob = read_batch([(a, STEPS * len(m))])[0]
        hh = hashlib.sha256(blob).hexdigest()[:16] if blob else "?"
        data[a] = m
        print(f"\n0x{a:08X}  n={len(m)}  sha={hh}")

    print("\n== per-bone difference between arrays ==")
    for i in range(len(ADDRS)):
        for j in range(i + 1, len(ADDRS)):
            a, b = data[ADDRS[i]], data[ADDRS[j]]
            n = min(len(a), len(b))
            same_rot = 0
            maxdiff = 0.0
            for k in range(n):
                d = max(abs(a[k][x] - b[k][x]) for x in (0, 1, 2, 4, 5, 6,
                                                         8, 9, 10))
                if d < 1e-4:
                    same_rot += 1
                maxdiff = max(maxdiff, d)
            print(f"  0x{ADDRS[i]:08X} vs 0x{ADDRS[j]:08X}: "
                  f"identical rotations {same_rot}/{n}  max diff {maxdiff:.4f}")

    print("\n== translation bbox per array ==")
    for a in ADDRS:
        m = data[a]
        t = np.array([[f[3], f[7], f[11]] for f in m])
        print(f"  0x{a:08X} n={len(m)} "
              f"x {t[:,0].min():7.1f}..{t[:,0].max():7.1f}  "
              f"y {t[:,1].min():7.1f}..{t[:,1].max():7.1f}  "
              f"z {t[:,2].min():7.1f}..{t[:,2].max():7.1f}")

    print("\n== first 6 matrices of each (row0, row1, row2, t) ==")
    for a in ADDRS:
        print(f"  0x{a:08X}")
        for k in range(6):
            f = data[a][k]
            print(f"    [{k:2d}] r0=({f[0]:6.3f},{f[1]:6.3f},{f[2]:6.3f}) "
                  f"r1=({f[4]:6.3f},{f[5]:6.3f},{f[6]:6.3f}) "
                  f"t=({f[3]:7.2f},{f[7]:7.2f},{f[11]:7.2f})")


if __name__ == "__main__":
    main()
