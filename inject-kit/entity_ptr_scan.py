"""entity_ptr_scan.py -- find the per-entity bone array pointer inside the entity.

Earlier attempts only probed entity+0x940..0x1040. The entity struct is much
larger (fields up to 0x7830), so the pointer may simply sit further out. This
scans the whole struct for qwords that point at a valid bone-matrix run.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
import skel_feed as F
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

import ctypes

k32 = ctypes.WinDLL("kernel32")
SPAN = 0x8000


def main():
    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    dummies = [e for e in ents if e["name"].startswith("npc")][:4]
    if not dummies:
        print("no dummies")
        return

    for e in dummies:
        a = e["inst"]
        blob = read_batch([(a, SPAN)])[0]
        if not blob:
            print(f"0x{a:X} unreadable")
            continue
        cands = []
        for i in range(0, len(blob) - 8, 8):
            p = struct.unpack_from("<Q", blob, i)[0]
            if 0x10000 < p < 0x7FFFFFFFFFFF and p % 0x10 == 0:
                cands.append((i, p))
        print(f"\nentity 0x{a:X}  {len(cands)} pointer candidates")
        heads = read_batch([(p, F.STEPS * F.NB) for _, p in cands])
        for (off, p), t in zip(cands, heads):
            if not t or len(t) < F.STEPS * F.NB:
                continue
            mats = [struct.unpack_from("<12f", t, k * F.STEPS)
                    for k in range(F.NB)]
            if sum(1 for m in mats if F.is_mat(m)) < F.NB - 2:
                continue
            s = F.fit_shift(mats)
            if s is None:
                continue
            z = [m[11] for m in mats]
            print(f"  entity+0x{off:05X} -> 0x{p:X}  shift={s}  "
                  f"head z={z[s + 12]:.1f} hip z={z[s + 4]:.1f}  <== ARRAY")


if __name__ == "__main__":
    main()
