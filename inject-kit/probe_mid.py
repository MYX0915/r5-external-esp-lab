"""probe_mid.py -- look for the bone matrix array hanging off the per-entity
studiohdr wrapper (entity+0xFD0 -> mid, mid+0x08 -> studiohdr).

Every entity has its own mid, so anything found here is per-entity by
construction. That would fix both the shared-pose problem and the ownership
problem in one go.
"""

import ctypes
import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

k32 = ctypes.WinDLL("kernel32")
STEPS = 0x30


def norm(v):
    return math.sqrt(sum(x * x for x in v))


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def mat_quality(blob):
    n = 0
    while (n + 1) * STEPS <= len(blob):
        f = struct.unpack_from("<12f", blob, n * STEPS)
        r0, r1, r2 = f[0:3], f[4:7], f[8:11]
        if not (all(0.85 < norm(r) < 1.15 for r in (r0, r1, r2))
                and abs(dot(r0, r1)) < 0.2 and abs(dot(r0, r2)) < 0.2
                and abs(dot(r1, r2)) < 0.2):
            break
        n += 1
    return n


def main():
    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    dummies = [e for e in ents if e["name"].startswith("npc")][:3]
    entaddrs = {e["inst"] for e in ents if e["inst"]}

    for e in dummies:
        a = e["inst"]
        b = read_batch([(a + 0xFD0, 8)])[0]
        mid = struct.unpack("<Q", b)[0]
        print(f"\n===== {e['name']} entity 0x{a:X}  mid 0x{mid:X} =====")
        blob = read_batch([(mid, 0x400)])[0]
        if not blob:
            print("  mid unreadable")
            continue
        cands = []
        for i in range(0, len(blob) - 8, 8):
            p = struct.unpack_from("<Q", blob, i)[0]
            if 0x10000 < p < 0x7FFFFFFFFFFF and p % 0x10 == 0:
                cands.append((i, p))
        print(f"  {len(cands)} pointers in mid+0x000..0x400")
        heads = read_batch([(p, STEPS * 8) for _, p in cands])
        for (off, p), t in zip(cands, heads):
            tag = ""
            if t:
                n = mat_quality(t)
                if n >= 2:
                    tr = [struct.unpack_from("<12f", t, k * STEPS)[3::4]
                          for k in range(n)]
                    tag = f"  <== MATRIX ARRAY n={n} t0={tr[0]}"
            note = ""
            if p in entaddrs:
                note = "  (points at an entity)"
            print(f"  mid+0x{off:03X} -> 0x{p:X}{note}{tag}")


if __name__ == "__main__":
    main()
