"""probe_walk.py -- breadth-first walk of the per-entity anim structure.

Starts at the entity's studiohdr wrapper (entity+0xFD0) and follows pointers
up to a given depth. At every node all qwords are tested as pointers to a
matrix3x4 array; a hit means we found that entity's own bone buffer.

usage: python probe_walk.py 0xENTITY [depth]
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
MODLO, MODHI = 0x7FF000000000, 0x800000000000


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


def plausible(p):
    return 0x10000 < p < 0x7FFFFFFFFFFF and not (MODLO <= p < MODHI)


def main():
    if len(sys.argv) > 1:
        ent = int(sys.argv[1], 16)
    else:
        h, shm = open_shm()
        try:
            _, _, ents = read_entities(shm)
        finally:
            k32.UnmapViewOfFile(ctypes.c_void_p(shm))
            k32.CloseHandle(ctypes.c_void_p(h))
        ent = [e for e in ents if e["name"].startswith("npc")][0]["inst"]
    depth = int(sys.argv[2]) if len(sys.argv) > 2 else 3

    seed = struct.unpack("<Q", read_batch([(ent + 0xFD0, 8)])[0])[0]
    print(f"entity 0x{ent:X}  mid 0x{seed:X}")

    level = [(seed, "mid")]
    seen = {seed}
    for d in range(depth + 1):
        if not level:
            break
        print(f"\n--- depth {d}: {len(level)} nodes ---")
        blobs = read_batch([(a, 0x300) for a, _ in level])
        nxt = []
        for (a, path), blob in zip(level, blobs):
            if not blob:
                continue
            q = mat_quality(blob)
            if q >= 8:
                print(f"  {path} 0x{a:X}  <== MATRIX ARRAY n={q}")
            ptrs = []
            for i in range(0, len(blob) - 8, 8):
                p = struct.unpack_from("<Q", blob, i)[0]
                if plausible(p) and p % 8 == 0:
                    ptrs.append((i, p))
            if not ptrs:
                continue
            heads = read_batch([(p, 0x10) for _, p in ptrs])
            keep = []
            for (i, p), t in zip(ptrs, heads):
                if not t:
                    continue
                qa = mat_quality(read_batch([(p, STEPS * 6)])[0] or b"")
                if qa >= 3:
                    print(f"  {path}+0x{i:03X} -> 0x{p:X}  <== MATRIX ARRAY "
                          f"n={qa}")
                if p not in seen:
                    seen.add(p)
                    keep.append((p, f"{path}+0x{i:03X}"))
            # print a few interesting ones for orientation
            for (i, p) in ptrs[:6]:
                print(f"    {path}+0x{i:03X} -> 0x{p:X}")
            nxt.extend(keep[:6])
        level = nxt[:40]


if __name__ == "__main__":
    main()
