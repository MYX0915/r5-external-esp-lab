"""probe_worldbone.py -- look for a per-entity bone cache in WORLD space.

The global scratch buffer the scanner keeps finding is origin-relative (feet at
z=0). A per-entity persistent cache is normally world-space: its matrix
translations sit around the entity's own world origin, so every bone lands
within a few metres of it.

That gives a very specific test: for every qword in the entity struct, does the
target hold >=6 consecutive valid matrix3x4 whose translations cluster within
300 units of the entity origin? Nothing else in the process looks like that.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
import skel_feed as F
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

import ctypes
import math

k32 = ctypes.WinDLL("kernel32")
SPAN = 0x8000
PROBES = 24


def main():
    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    players = [e for e in ents if e["name"] and
               not e["name"].startswith("prop") and e["hp"] > 0][:3]
    if not players:
        print("no players")
        return

    for e in players:
        a = e["inst"]
        ox, oy, oz = e["pos"]
        blob = read_batch([(a, SPAN)])[0]
        if not blob:
            print(f"0x{a:X} unreadable")
            continue
        cands = []
        for off in range(0, len(blob) - 8, 8):
            p = struct.unpack_from("<Q", blob, off)[0]
            if 0x10000 < p < 0x7FFFFFFFFFFF and p % 0x10 == 0:
                cands.append((off, p))
        print(f"\nentity 0x{a:X} origin=({ox:.0f},{oy:.0f},{oz:.0f})  "
              f"{len(cands)} pointer candidates")

        hits = 0
        for i in range(0, len(cands), 8):
            batch = cands[i:i + 8]
            res = read_batch([(p, F.STEPS * PROBES) for _, p in batch],
                             timeout=1.5)
            for (off, p), t in zip(batch, res):
                if not t or len(t) < F.STEPS * 6:
                    continue
                mats = [struct.unpack_from("<12f", t, k * F.STEPS)
                        for k in range(len(t) // F.STEPS)]
                good = [m for m in mats if F.is_mat(m)]
                if len(good) < 6:
                    continue
                d = [math.dist((m[3], m[7], m[11]), (ox, oy, oz))
                     for m in good[:12]]
                near = sum(1 for x in d if x < 300.0)
                if near >= 6:
                    hits += 1
                    z = [m[11] for m in good]
                    print(f"  entity+0x{off:05X} -> 0x{p:X}  valid={len(good)} "
                          f"near={near}  z={min(z):.0f}..{max(z):.0f}  "
                          f"<== WORLD BONE CACHE")
        if not hits:
            print("  none found")


if __name__ == "__main__":
    main()
