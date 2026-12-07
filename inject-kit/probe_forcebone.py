"""probe_forcebone.py -- test the community bone-array chain.

    bone_array = *(entity + m_nForceBone + 0x48)
    m_nForceBone candidates: 0xDA0 (this project's offset table) -> 0xDE8
                             0xDB8 (UC 2026 post)                -> 0xE00
    fallback: m_bSequenceFinished(0xE04) - 0x1C            -> 0xDE8

A real per-entity bone cache must satisfy, for a standing character:
    feet z ~ 0, head z ~ 55..65, lateral spread ~15..40, and its baked yaw must
equ... the entity yaw from entity+0x390. Unlike the global scratch buffer this
should exist for EVERY entity and stay put.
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
CANDS = [("m_nForceBone(0xDA0)+0x48", 0xDE8),
         ("UC m_nForceBone(0xDB8)+0x48", 0xE00),
         ("m_bSequenceFinished-0x1C", 0xDE8)]


def main():
    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    players = [e for e in ents if e["name"] and
               not e["name"].startswith("prop") and e["hp"] > 0]
    print(f"{len(players)} players\n")

    for e in players:
        a = e["inst"]
        q = read_batch([(a + 0x390, 12)])[0]
        eyaw = struct.unpack("<3f", q)[1] if q else None
        print(f"entity 0x{a:X} yaw={eyaw if eyaw is None else round(eyaw, 1)}")
        seen = set()
        for label, off in CANDS:
            if off in seen:
                continue
            seen.add(off)
            b = read_batch([(a + off, 8)])[0]
            if not b:
                print(f"   +0x{off:X} {label}: unreadable")
                continue
            p = struct.unpack("<Q", b)[0]
            print(f"   +0x{off:X} {label}: 0x{p:X}")
            if not (0x10000 < p < 0x7FFFFFFFFFFF):
                continue
            blob = read_batch([(p, F.STEPS * 70)])[0]
            if not blob:
                print(f"      -> array unreadable")
                continue
            mats = [struct.unpack_from("<12f", blob, i * F.STEPS)
                    for i in range(len(blob) // F.STEPS)]
            valid = sum(1 for m in mats if F.is_mat(m))
            z = [m[11] for m in mats]
            s = F.fit_shift(mats)
            sane = F.skeleton_sane(mats, s) if s is not None else False
            yaw = F.yaw_of(mats, s) if s is not None else None
            print(f"      mats={len(mats)} valid={valid} "
                  f"z={min(z):.1f}..{max(z):.1f} shift={s} sane={sane} "
                  f"yaw={None if yaw is None else round(yaw, 1)}")


if __name__ == "__main__":
    main()
