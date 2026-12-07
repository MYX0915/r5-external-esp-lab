"""place_test.py -- work out how model space maps to world space.

The bone array holds model-space translations with the root at the origin, so
placing it needs both the entity transform and the right axis convention.
This prints, for the nearest entity, how the 101 joints project under several
hypotheses, so the right one can be picked from the numbers instead of guessed.
"""

import ctypes
import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

k32 = ctypes.WinDLL("kernel32")
RVA_CAM = 0x6376390
W, H = 1920, 1080
SKEL = 0x2733CFC0
NBONE = 101


def main():
    base = int(sys.argv[1], 16)

    mb = read_batch([(base + RVA_CAM, 64)])[0]
    if not mb:
        print("camera read failed")
        return
    m = struct.unpack("<16f", mb)
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    cam = (m[3], m[7], m[11])
    print(f"camera ({cam[0]:.1f},{cam[1]:.1f},{cam[2]:.1f})")

    h, shm = open_shm()
    try:
        cams, ang, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    print(f"shm cam ({cams[0]:.1f},{cams[1]:.1f},{cams[2]:.1f})  ents={len(ents)}")

    blob = read_batch([(SKEL, 0x30 * NBONE)])[0]
    if not blob:
        print(f"bone array 0x{SKEL:X} unreadable (address likely stale)")
        return
    bones = []
    for k in range(NBONE):
        f = struct.unpack_from("<12f", blob, k * 0x30)
        bones.append((f[3], f[7], f[11]))
    print(f"bones {len(bones)}  root {bones[0]}")
    for ax in range(3):
        v = [b[ax] for b in bones]
        print(f"  axis{ax}: {min(v):8.1f} .. {max(v):8.1f}  span {max(v)-min(v):7.1f}")

    def proj(p):
        rx, ry, rz = p[0]-cam[0], p[1]-cam[1], p[2]-cam[2]
        vx = rx*right[0] + ry*right[1] + rz*right[2]
        vy = rx*up[0] + ry*up[1] + rz*up[2]
        vz = -(rx*fwd[0] + ry*fwd[1] + rz*fwd[2])
        if vz <= 0.1:
            return None
        s = (W/2.0) / math.tan(math.radians(106.1)/2)
        return (W/2 + (vx/vz)*s, H/2 - (vy/vz)*s)

    # nearest entity
    ents = [e for e in ents if e["name"]] or ents
    near = min(ents, key=lambda e: sum((e["pos"][i]-cam[i])**2 for i in range(3)))
    ex, ey, ez = near["pos"]
    print(f"\nnearest entity {near['name'][:18]!r} at "
          f"({ex:.0f},{ey:.0f},{ez:.0f})")

    hyps = {
        "as-is":        lambda b: (ex+b[0], ey+b[1], ez+b[2]),
        "z-flip":       lambda b: (ex+b[0], ey+b[1], ez-b[2]),
        "z-up from -z": lambda b: (ex+b[0], ey+b[1], ez+(b[2]+104.9)),
        "swap yz":      lambda b: (ex+b[0], ey+b[2], ez+b[1]),
        "swap yz flip": lambda b: (ex+b[0], ey-b[2], ez+b[1]),
    }
    for name, fn in hyps.items():
        pts = [proj(fn(b)) for b in bones]
        on = [p for p in pts if p and 0 <= p[0] < W and 0 <= p[1] < H]
        if not on:
            print(f"  {name:14s} on=  0/101")
            continue
        xs = [p[0] for p in on]
        ys = [p[1] for p in on]
        print(f"  {name:14s} on={len(on):3d}/101  "
              f"x {min(xs):6.0f}..{max(xs):6.0f}  "
              f"y {min(ys):6.0f}..{max(ys):6.0f}  "
              f"height {max(ys)-min(ys):5.0f}px")


if __name__ == "__main__":
    main()
