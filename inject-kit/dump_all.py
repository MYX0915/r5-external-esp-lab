"""dump_all.py -- print every bone of a candidate array with coordinates.

Prints index, model-space position and the bone's local X axis direction, sorted
by height, so the real joint indices can be read off numerically and cross
checked against the studiohdr name list (def_c_head, def_l_shoulder, ...).
"""

import struct
import sys

import numpy as np

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

STEPS = 0x30


def load(addr, maxb=90):
    blob = read_batch([(addr, STEPS * maxb)])[0]
    out = []
    for k in range(len(blob) // STEPS):
        f = struct.unpack_from("<12f", blob, k * STEPS)
        r0 = np.array(f[0:3])
        n0 = np.linalg.norm(r0)
        if not (0.85 < n0 < 1.15):
            break
        out.append((k, (f[3], f[7], f[11]), (f[0], f[1], f[2]),
                    (f[4], f[5], f[6])))
    return out


def main():
    addr = int(sys.argv[1], 16) if len(sys.argv) > 1 else 0x29685440
    bones = load(addr)
    print(f"0x{addr:X}: {len(bones)} bones\n")
    print(" idx        x        y        z     |  x-axis (nx,ny,nz)")
    for k, (x, y, z), r0, _ in bones:
        n = np.linalg.norm(r0) or 1
        print(f" {k:3d} {x:8.2f} {y:8.2f} {z:8.2f}     | "
              f"{r0[0]/n:6.3f} {r0[1]/n:6.3f} {r0[2]/n:6.3f}")

    print("\n== nonzero bones sorted by z desc ==")
    nz = [b for b in bones if abs(b[1][0]) + abs(b[1][1]) + abs(b[1][2]) > 0.01]
    for k, (x, y, z), r0, _ in sorted(nz, key=lambda b: -b[1][2]):
        print(f" {k:3d}  z={z:7.2f}  x={x:7.2f}  y={y:7.2f}  "
              f"r={np.hypot(x, y):6.2f}")


if __name__ == "__main__":
    main()
