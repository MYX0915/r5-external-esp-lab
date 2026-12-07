"""fit_rot.py -- solve the model-space -> world rotation by fitting, not guessing.

Given one bone matrix array (model space, relative to entity origin) and the
entity list, project the skeleton for every candidate rotation offset and score
it against the data we already trust:

    top of box   = proj(origin + 72 units up)
    bottom       = proj(origin)

The skeleton's projected vertical extent should line up with that, and the
horizontal centre should sit on the entity. The offset with the smallest error
is the answer; nothing is assumed about +90 or -90.

usage: python fit_rot.py [bone_addr]
"""

import ctypes
import math
import struct
import sys

import numpy as np

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

k32 = ctypes.WinDLL("kernel32")
RVA_CAM = 0x6376390
W, H = 1920, 1080
FOV = 106.1
ENT_H = 72.0


def module_base():
    last = None
    with open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
              errors="replace") as f:
        for line in f:
            if "feed scan" in line and "mb=0x" in line:
                last = line
    return int(last.split("mb=0x")[1].split()[0], 16)


def load_bones(addr, maxb=160):
    blob = read_batch([(addr, 0x30 * maxb)])[0]
    if not blob:
        return []
    out = []
    for k in range(len(blob) // 0x30):
        f = struct.unpack_from("<12f", blob, k * 0x30)
        r0, r1, r2 = np.array(f[0:3]), np.array(f[4:7]), np.array(f[8:11])
        ok = all(0.85 < np.linalg.norm(r) < 1.15 for r in (r0, r1, r2))
        t = (f[3], f[7], f[11])
        if ok and all(x == x and abs(x) < 1e5 for x in t):
            out.append(t)
        elif out:
            break
    return out


def main():
    base = module_base()
    h, shm = open_shm()
    try:
        cam, ang, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    m = struct.unpack("<16f", read_batch([(base + RVA_CAM, 64)])[0])
    right = np.array([m[0], m[4], m[8]])
    up = np.array([m[1], m[5], m[9]])
    fwd = np.array([m[2], m[6], m[10]])
    cpos = np.array([m[3], m[7], m[11]])
    sc = (W / 2.0) / math.tan(math.radians(FOV) / 2)

    def proj(p):
        r = p - cpos
        vx, vy, vz = r @ right, r @ up, -(r @ fwd)
        if vz <= 1.0:
            return None
        return (W / 2 + vx / vz * sc, H / 2 - vy / vz * sc)

    addr = int(sys.argv[1], 16) if len(sys.argv) > 1 else 0x2733CFC0
    ts = load_bones(addr)
    print(f"bones 0x{addr:X}: {len(ts)} valid matrices")
    if len(ts) < 40:
        print("array stale or wrong; rerun scanmat")
        return
    tsa = np.array(ts)
    zs = tsa[:, 2]
    z0, z1 = np.percentile(zs, 5), np.percentile(zs, 95)
    zspan = z1 - z0
    print(f"z percentile span {zspan:.1f}  (raw bbox "
          f"{zs.min():.1f}..{zs.max():.1f})")

    targets = []
    for e in ents:
        if not e["name"] or e["name"].startswith("prop"):
            continue
        ex, ey, ez = e["pos"]
        o = np.array(e["pos"], dtype=float)
        pb = proj(o)
        pt = proj(o + np.array([0, 0, ENT_H]))
        if not pb or not pt:
            continue
        yaw = None
        q = read_batch([(e["inst"] + 0x390, 12)])[0]
        if q:
            y = struct.unpack("<3f", q)[1]
            if y == y and abs(y) < 1e4:
                yaw = y
        targets.append((e["name"], o, pb, pt, yaw))

    print(f"targets: {len(targets)}")

    scales = [1.0, ENT_H / zspan if zspan else 1.0]
    rows = []
    for name, o, pb, pt, yaw in targets:
        best = []
        for s in scales:
            zs2 = tsa[:, 2] * s
            lz = zs2 - np.percentile(zs2, 5)
            for deg in range(0, 360, 3):
                th = math.radians(deg)
                c, sn = math.cos(th), math.sin(th)
                # rotate the model XY footprint by theta, on top of the entity yaw
                base_th = math.radians(yaw or 0.0)
                # the candidate rotation replaces, not adds to, the yaw: the
                # fitted angle IS the model->world orientation
                wx = tsa[:, 0] * c - tsa[:, 1] * sn
                wy = tsa[:, 0] * sn + tsa[:, 1] * c
                wx *= s
                wy *= s
                pts = np.stack([o[0] + wx, o[1] + wy, o[2] + lz], axis=1)
                R = pts - cpos
                vx = R @ right
                vy = R @ up
                vz = -(R @ fwd)
                ok = vz > 1.0
                if ok.sum() < len(pts) * 0.8:
                    continue
                sx = W / 2 + vx[ok] / vz[ok] * sc
                sy = H / 2 - vy[ok] / vz[ok] * sc
                ymin, ymax = sy.min(), sy.max()
                xmid = (sx.min() + sx.max()) / 2
                err = (abs(ymin - pt[1]) + abs(ymax - pb[1])
                       + 0.6 * abs(xmid - (pb[0] + pt[0]) / 2))
                best.append((err, deg, s, ymin, ymax))
        if not best:
            continue
        best.sort()
        top = best[0]
        rows.append((name, yaw, top))
        print(f"\n{name[:18]:18s} yaw={(-1 if yaw is None else yaw):7.1f}  "
              f"boxy {pt[1]:.0f}..{pb[1]:.0f}")
        for err, deg, s, ymin, ymax in best[:4]:
            print(f"    theta={deg:3d}  scale={s:.3f}  err={err:7.1f}  "
                  f"sky {ymin:6.0f}..{ymax:6.0f}")

    if rows:
        degs = [r[2][1] for r in rows]
        print(f"\nbest theta per entity: {degs}")


if __name__ == "__main__":
    main()
