"""diag_stick.py -- find where the stick figure collapses.

Prints, for one entity, every stage of the pipeline so the collapse is visible
in the numbers rather than guessed:
  1. raw bone translations (are X/Y actually spread?)
  2. joint positions in model space
  3. after yaw rotation
  4. after translation to the entity (with min_z correction)
  5. projected screen coordinates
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

JOINTS = {
    "head":   (0.50, 0.50, 0.96),
    "neck":   (0.50, 0.50, 0.86),
    "chest":  (0.50, 0.50, 0.74),
    "pelvis": (0.50, 0.50, 0.52),
    "l_sho":  (0.36, 0.50, 0.80),
    "r_sho":  (0.64, 0.50, 0.80),
    "l_elb":  (0.30, 0.50, 0.66),
    "r_elb":  (0.70, 0.50, 0.66),
    "l_hand": (0.26, 0.50, 0.52),
    "r_hand": (0.74, 0.50, 0.52),
    "l_hip":  (0.43, 0.50, 0.50),
    "r_hip":  (0.57, 0.50, 0.50),
    "l_knee": (0.42, 0.50, 0.27),
    "r_knee": (0.58, 0.50, 0.27),
    "l_foot": (0.41, 0.50, 0.02),
    "r_foot": (0.59, 0.50, 0.02),
}


def main():
    base = int(sys.argv[1], 16)
    bone = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x2733CFC0

    blob = read_batch([(bone, 0x30 * 140)])[0]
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
    print(f"STEP1 raw bones n={len(ts)}")
    print(f"  X {bx0:8.2f}..{bx1:8.2f}  spread {bx1-bx0:7.2f}")
    print(f"  Y {by0:8.2f}..{by1:8.2f}  spread {by1-by0:7.2f}")
    print(f"  Z {bz0:8.2f}..{bz1:8.2f}  spread {bz1-bz0:7.2f}")
    print("  distinct X values (first 12):",
          sorted({round(t[0], 1) for t in ts})[:12])

    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    ents = [e for e in ents if e["name"]]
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
            return None, vz
        return (W/2 + (vx/vz)*sc, H/2 - (vy/vz)*sc), vz

    e = max(ents, key=lambda x: x["name"].count("dummie")) if ents else None
    ents = [x for x in ents if x["name"].startswith("npc_")] or ents
    for e in ents:
        a = e.get("addr") or e.get("inst")
        if not a:
            continue
        ex, ey, ez = e["pos"]
        q = read_batch([(a + 0x390, 12)])[0]
        yaw = math.radians(struct.unpack("<3f", q)[1]) if q else 0.0
        cy, sy = math.cos(yaw), math.sin(yaw)
        print(f"\nSTEP2-5 entity {e['name'][:14]} "
              f"pos=({ex:.0f},{ey:.0f},{ez:.0f}) yaw={math.degrees(yaw):.1f}")

        # world coordinates with min_z correction
        rows = []
        for name, (fx, fy, fz) in JOINTS.items():
            lx = bx0 + fx*(bx1-bx0)
            ly = by0 + fy*(by1-by0)
            lz = bz0 + fz*(bz1-bz0) - bz0        # subtract min_z -> 0..height
            rx2 = lx*cy - ly*sy
            ry2 = lx*sy + ly*cy
            wp = (ex + rx2, ey + ry2, ez + lz)
            sp, vz = proj(wp)
            rows.append((name, lx, ly, lz, rx2, ry2, wp, sp, vz))

        if rows:
            print(f"  {'joint':8s} {'lx':>7s} {'ly':>7s} {'lz':>7s} "
                  f"{'rx':>7s} {'ry':>7s} | {'screen':>16s}")
            for name, lx, ly, lz, rx2, ry2, wp, sp, vz in rows:
                s = f"({sp[0]:7.0f},{sp[1]:7.0f})" if sp else "   offscreen   "
                print(f"  {name:8s} {lx:7.1f} {ly:7.1f} {lz:7.1f} "
                      f"{rx2:7.1f} {ry2:7.1f} | {s}  vz={vz:6.1f}")
            sx = [r[7][0] for r in rows if r[7]]
            sy2 = [r[7][1] for r in rows if r[7]]
            if sx:
                print(f"  screen X spread {max(sx)-min(sx):.0f}px  "
                      f"Y spread {max(sy2)-min(sy2):.0f}px")
        break


if __name__ == "__main__":
    main()
