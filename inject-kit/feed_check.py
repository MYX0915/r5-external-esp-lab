"""feed_check.py -- what is actually being fed for每个实体。

Prints, per entity, which array it got and the extents of its 15 joints in
model space. A collapsed figure shows up immediately: a real character has a
vertical span of roughly 55..70 units and a lateral spread of 15..40.
"""

import ctypes
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
import skel_feed as F
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

k32 = ctypes.WinDLL("kernel32")


def main():
    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    players = [e for e in ents if e["name"] and
               not e["name"].startswith("prop") and e["hp"] > 0]
    print(f"{len(players)} players")

    arrays = {}
    for lo, hi in F.SCAN_WINDOWS:
        arrays.update(F.scan_range(lo, hi))
    print(f"{len(arrays)} arrays found")

    for e in players:
        q = read_batch([(e["inst"] + 0x390, 12)])[0]
        if not q:
            continue
        yaw = struct.unpack("<3f", q)[1]
        cand = sorted(((abs((ay - yaw + 180) % 360 - 180), a, ay)
                       for a, ay in arrays.items()))[:2]
        print(f"\nentity 0x{e['inst']:X} yaw={yaw:6.1f}")
        for d, a, ay in cand:
            blob = read_batch([(a, F.STEPS * F.NB)])[0]
            if not blob:
                continue
            mats = [struct.unpack_from("<12f", blob, i * F.STEPS)
                    for i in range(F.NB)]
            pts = [(mats[i][3], mats[i][7], mats[i][11]) for i in F.JOINTS]
            xs = [p[0] for p in pts]
            ys = [p[1] for p in pts]
            zs = [p[2] for p in pts]
            print(f"   array 0x{a:X} yaw={ay:6.1f} d={d:5.1f}  "
                  f"x {min(xs):6.1f}..{max(xs):6.1f} "
                  f"y {min(ys):6.1f}..{max(ys):6.1f} "
                  f"z {min(zs):6.1f}..{max(zs):6.1f}")


if __name__ == "__main__":
    main()
