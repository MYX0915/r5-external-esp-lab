"""skel_check.py -- print the joints actually being fed for the closest entity.

Reads the same arrays the feeder uses and prints each of the 15 joints in model
space (relative to the entity origin), so the numbers can be compared with the
verified layout:
    def_c_head   z ~ 57      def_c_hip     z ~ 39
    def_l_thigh  z ~ 33      def_l_knee    z ~ 18      def_l_ankle z ~ 3
"""

import ctypes
import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities
import skel_feed as F

k32 = ctypes.WinDLL("kernel32")


def main():
    h, shm = open_shm()
    try:
        cam, ang, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    players = [e for e in ents if e["name"] and not e["name"].startswith("prop")
               and e["hp"] > 0]
    print(f"cam={cam} ang={ang}")
    for e in players:
        print(f"  {e['name']:14s} 0x{e['inst']:X} pos=({e['pos'][0]:.0f},"
              f"{e['pos'][1]:.0f},{e['pos'][2]:.0f})")

    arrays = F.scan_arrays()
    print(f"\narrays: { {hex(a): round(y,1) for a,y in arrays.items()} }")

    for e in players[:6]:
        q = read_batch([(e["inst"] + 0x390, 12)])[0]
        if not q:
            continue
        yaw = struct.unpack("<3f", q)[1]
        best, bd = None, 1e9
        for a, ay in arrays.items():
            d = abs((ay - yaw + 180) % 360 - 180)
            if d < bd:
                bd, best = d, a
        if best is None:
            continue
        blob = read_batch([(best, F.STEPS * F.NB)])[0]
        if not blob:
            continue
        mats = [struct.unpack_from("<12f", blob, i * F.STEPS)
                for i in range(F.NB)]
        print(f"\n{e['name']} yaw={yaw:.1f} -> 0x{best:X} (d={bd:.1f})")
        print("  joints (model space, relative to origin):")
        names = ["head", "neck", "hip", "l_sho", "l_elb", "l_wri",
                 "r_sho", "r_elb", "r_wri", "l_thi", "l_knee", "l_ank",
                 "r_thi", "r_knee", "r_ank"]
        for n, idx in zip(names, F.JOINTS):
            f = mats[idx]
            print(f"    {n:6s} idx={idx:2d}  ({f[3]:7.2f}, {f[7]:7.2f}, "
                  f"{f[11]:7.2f})")
        zs = [m[11] for m in mats]
        print(f"  z range {min(zs):.1f}..{max(zs):.1f}")


if __name__ == "__main__":
    main()
