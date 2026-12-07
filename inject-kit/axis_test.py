"""axis_test.py -- work out which model axis is the character's lateral axis.

Standing to the side of a target, the correct lateral axis must project to a
wide horizontal spread on screen. All six permutations of the two horizontal
model axes are tried and the screen spreads printed, so the right mapping is
read off the numbers instead of assumed.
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
FOV = 106.1

PERMS = [
    ("x,y",   lambda x, y: (x, y)),
    ("y,x",   lambda x, y: (y, x)),
    ("x,-y",  lambda x, y: (x, -y)),
    ("-x,y",  lambda x, y: (-x, y)),
    ("y,-x",  lambda x, y: (y, -x)),
    ("-y,x",  lambda x, y: (-y, x)),
]


def main():
    mb = [l for l in open(r"C:\ProgramData\kmaplog.txt",
                           encoding="utf-8", errors="replace")
          if "feed scan" in l][-1]
    base = int(mb.split("mb=0x")[1].split()[0], 16)
    bone = int(sys.argv[1], 16) if len(sys.argv) > 1 else 0x2733CFC0

    blob = read_batch([(bone, 0x30*140)])[0]
    if not blob:
        print("bone unreadable")
        return
    ts = []
    for k in range(len(blob)//0x30):
        f = struct.unpack_from("<12f", blob, k*0x30)
        t = (f[3], f[7], f[11])
        if all(x == x and abs(x) < 1e5 for x in t):
            ts.append(t)
    xs = [t[0] for t in ts]
    ys = [t[1] for t in ts]
    zs = [t[2] for t in ts]
    bx0, bx1 = min(xs), max(xs)
    by0, by1 = min(ys), max(ys)
    bz0, bz1 = min(zs), max(zs)
    print(f"bone bbox size ({bx1-bx0:.1f}, {by1-by0:.1f}, {bz1-bz0:.1f})")

    m = struct.unpack("<16f", read_batch([(base + RVA_CAM, 64)])[0])
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    cpos = (m[3], m[7], m[11])
    sc = (W/2.0) / math.tan(math.radians(FOV)/2)

    def proj(p):
        rx, ry, rz = p[0]-cpos[0], p[1]-cpos[1], p[2]-cpos[2]
        vx = rx*right[0] + ry*right[1] + rz*right[2]
        vy = rx*up[0] + ry*up[1] + rz*up[2]
        vz = -(rx*fwd[0] + ry*fwd[1] + rz*fwd[2])
        if vz <= 0.1:
            return None
        return (W/2 + (vx/vz)*sc, H/2 - (vy/vz)*sc)

    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    # nearest entity that is actually in front
    def front(e):
        p = e["pos"]
        r = (p[0]-cpos[0], p[1]-cpos[1], p[2]-cpos[2])
        vz = -(r[0]*fwd[0] + r[1]*fwd[1] + r[2]*fwd[2])
        return vz

    cands = [e for e in ents if e["name"] and front(e) > 50]
    cands.sort(key=front)
    for e in cands[:3]:
        a = e.get("addr") or e.get("inst")
        if not a:
            continue
        q = read_batch([(a + 0x390, 12)])[0]
        if not q:
            continue
        yaw = math.radians(struct.unpack("<3f", q)[1])
        cy, sy = math.cos(yaw), math.sin(yaw)
        ex, ey, ez = e["pos"]
        vzs = front(e)
        print(f"\nentity {e['name'][:14]:16s} yaw={math.degrees(yaw):7.1f}  "
              f"dist={vzs:6.0f}")
        for label, fn in PERMS:
            xs2, ys2 = [], []
            ok = True
            for fz in (0.02, 0.25, 0.5, 0.75, 0.95):
                for fu in (0.2, 0.5, 0.8):
                    for fv in (0.2, 0.5, 0.8):
                        mx = bx0 + fu*(bx1-bx0)
                        my = by0 + fv*(by1-by0)
                        u, v = fn(mx, my)
                        lz = bz0 + fz*(bz1-bz0) - bz0
                        p = proj((ex + u*cy - v*sy, ey + u*sy + v*cy, ez + lz))
                        if p:
                            xs2.append(p[0])
                            ys2.append(p[1])
                        else:
                            ok = False
            if xs2:
                print(f"    {label:5s}  X {max(xs2)-min(xs2):6.0f}px   "
                      f"Y {max(ys2)-min(ys2):6.0f}px  n={len(xs2)}")
            else:
                print(f"    {label:5s}  all offscreen")


if __name__ == "__main__":
    main()
