"""scan_world_arrays.py -- hunt for WORLD-space matrix runs near any entity.

Every scan so far only accepted origin-relative bone arrays (feet at z=0,
bounded spread). A per-entity persistent cache stored in world space would have
been rejected by that test and silently skipped.

So: take the entity origins, then look through a heap window for runs of valid
matrix3x4 whose translations cluster within a few hundred units of one of those
origins.
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
import skel_feed as F
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

import ctypes

k32 = ctypes.WinDLL("kernel32")
CHUNK = 0x40000
OVERLAP = 0x2000


def main():
    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    players = [(e["inst"], e["pos"]) for e in ents
               if e["name"] and not e["name"].startswith("prop")
               and e["hp"] > 0]
    print(f"{len(players)} players")

    for lo, hi in F.SCAN_WINDOWS:
        a = lo
        while a < hi:
            n = min(CHUNK, hi - a)
            if n <= OVERLAP:
                break
            blob = read_batch([(a, n)], timeout=2.0)[0]
            if blob:
                cnt = len(blob) // F.STEPS
                mats = [struct.unpack_from("<12f", blob, i * F.STEPS)
                        for i in range(cnt)]
                valid = [F.is_mat(m) for m in mats]
                i = 0
                while i < cnt:
                    if not valid[i]:
                        i += 1
                        continue
                    j = i
                    while j < cnt and valid[j]:
                        j += 1
                    if j - i >= 20:
                        ts = [(mats[k][3], mats[k][7], mats[k][11])
                              for k in range(i, min(j, i + 20))]
                        for inst, p in players:
                            near = sum(1 for t in ts if math.dist(t, p) < 300)
                            if near >= 10:
                                print(f"  WORLD RUN 0x{a + i * F.STEPS:X} "
                                      f"len={j - i} near entity 0x{inst:X} "
                                      f"({near}/20 bones within 300u)")
                                break
                    i = j
            a += n - OVERLAP
        print(f"  window 0x{lo:X}..0x{hi:X} done", flush=True)


if __name__ == "__main__":
    main()
