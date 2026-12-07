"""label_bones.py -- plot the bone array in MODEL space with index labels.

World projection is currently untrustworthy (rotation unsolved), so this draws
the raw model-space translations instead: a front view (Y-Z) and a side view
(X-Z). Bone indices are printed next to each point, which lets the real joint
indices be read off directly -- head, hands, elbows, hips, knees, feet.

usage: python label_bones.py [bone_addr] [outfile]
"""

import struct
import sys

import cv2
import numpy as np

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

STEPS = 0x30


def load(addr, maxb=170):
    blob = read_batch([(addr, STEPS * maxb)])[0]
    out = []
    for k in range(len(blob) // STEPS):
        f = struct.unpack_from("<12f", blob, k * STEPS)
        r0, r1, r2 = np.array(f[0:3]), np.array(f[4:7]), np.array(f[8:11])
        ok = all(0.85 < np.linalg.norm(r) < 1.15 for r in (r0, r1, r2))
        t = (f[3], f[7], f[11])
        if ok and all(x == x and abs(x) < 1e5 for x in t):
            out.append((k, t))
        elif out:
            break
    return out


def panel(pts, ax_h, ax_v, title, size=(760, 940)):
    W, H = size
    canvas = np.full((H, W, 3), 245, np.uint8)
    hs = [p[1][ax_h] for p in pts]
    vs = [p[1][ax_v] for p in pts]
    h0, h1, v0, v1 = min(hs), max(hs), min(vs), max(vs)
    sh, sv = h1 - h0 or 1, v1 - v0 or 1
    s = min((W - 90) / sh, (H - 110) / sv)

    def sx(v):
        return int(45 + (v - h0) * s)

    def sy(v):
        return int(H - 60 - (v - v0) * s)

    cv2.putText(canvas, title, (14, 26), cv2.FONT_HERSHEY_SIMPLEX, 0.7,
                (20, 20, 20), 2)
    for idx, t in pts:
        x, y = sx(t[ax_h]), sy(t[ax_v])
        cv2.circle(canvas, (x, y), 3, (0, 0, 220), -1)
        cv2.putText(canvas, str(idx), (x + 4, y - 4),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.34, (60, 60, 60), 1)
    return canvas


def main():
    addr = int(sys.argv[1], 16) if len(sys.argv) > 1 else 0x2733CFC0
    out = sys.argv[2] if len(sys.argv) > 2 else r"obj\bone_labels.png"
    pts = load(addr)
    print(f"0x{addr:X}: {len(pts)} bones")
    if len(pts) < 40:
        print("array stale; rerun scanmat")
        return
    t = np.array([p[1] for p in pts])
    print(f"model bbox X {t[:,0].min():.1f}..{t[:,0].max():.1f}")
    print(f"model bbox Y {t[:,1].min():.1f}..{t[:,1].max():.1f}")
    print(f"model bbox Z {t[:,2].min():.1f}..{t[:,2].max():.1f}")

    a = panel(pts, 1, 2, "front view  (YZ)")
    b = panel(pts, 0, 2, "side view  (XZ)")
    cv2.imwrite(out, np.hstack([a, b]))
    print(f"wrote {out}")

    zs = sorted(pts, key=lambda p: -p[1][2])
    print("\n8 highest (head candidates):",
          [(i, f"{x:.0f}", f"{y:.0f}", f"{z:.0f}") for i, (x, y, z) in zs[:8]])
    print("8 lowest (foot candidates):",
          [(i, f"{x:.0f}", f"{y:.0f}", f"{z:.0f}") for i, (x, y, z) in zs[-8:]])


if __name__ == "__main__":
    main()
