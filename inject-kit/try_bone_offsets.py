"""try_bone_offsets.py -- test a list of known-community bone-array offsets.

For each candidate offset, read the qword there; if it is a pointer, check
whether the target starts an array of matrix3x4 whose translations cluster
around the entity origin (which is what a skeleton looks like).
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

OFFSETS = [
    0x1D0, 0x1E0, 0x250, 0x280, 0x2B0, 0x2D0, 0x300, 0x350, 0x3C0, 0x3D0,
    0x560, 0x570, 0x620, 0x6C0, 0x750, 0x9B0, 0x9C0, 0x9D0,
    0xDB0, 0xDB8, 0xDC0, 0xDC8, 0xDD0, 0xDD8, 0xDE0, 0xDF0,
    0xE00, 0xE10, 0xE20, 0xE40, 0xE80, 0xEC0, 0xF00,
    0xFA0, 0xFC0, 0xFD0, 0xFE0,
    0x1000, 0x1010, 0x1020, 0x1030, 0x1050, 0x1058, 0x1060, 0x10A0,
    0x10B0, 0x1110, 0x11C0, 0x1200, 0x1240, 0x1300, 0x1340,
    0x16A0, 0x1A00, 0x1B00, 0x1E00, 0x2000,
]


def main():
    ent = int(sys.argv[1], 16)
    r = read_batch([(ent + 0x376C, 12)])[0]
    org = struct.unpack_from("<3f", r) if r else (0, 0, 0)
    print(f"entity 0x{ent:X} origin=({org[0]:.0f},{org[1]:.0f},{org[2]:.0f})")

    vals = read_batch([(ent + o, 8) for o in OFFSETS])
    ptrs = []
    for o, b in zip(OFFSETS, vals):
        if not b:
            continue
        v = struct.unpack_from("<Q", b)[0]
        if 0x10000 < v < 0x7FFFFFFFFFFF and v % 8 == 0:
            ptrs.append((o, v))
    print(f"pointer-valued offsets: {len(ptrs)}")

    if not ptrs:
        return

    blobs = read_batch([(v, 0x600) for _, v in ptrs])
    rows = []
    for (o, v), blob in zip(ptrs, blobs):
        if not blob or len(blob) < 0x60:
            rows.append((o, v, -1, 0, 0.0))
            continue
        near = 0
        total = 0
        mind = 1e9
        for k in range(0, len(blob) - 0x30, 0x30):
            vals12 = struct.unpack_from("<12f", blob, k)
            if any(x != x or abs(x) > 1e6 for x in vals12):
                continue
            total += 1
            tx, ty, tz = vals12[3], vals12[7], vals12[11]
            d = ((tx - org[0]) ** 2 + (ty - org[1]) ** 2 +
                 (tz - org[2]) ** 2) ** 0.5
            if d < mind:
                mind = d
            if d < 400:
                near += 1
        rows.append((o, v, near, total, mind))

    print(f"\n  {'offset':>8} {'pointer':>14} {'near':>5} {'total':>6} {'minDist':>9}")
    for o, v, near, total, mind in sorted(rows, key=lambda x: -(x[2] if x[2] > 0 else -1)):
        flag = "  <== candidate" if near >= 5 else ""
        print(f"  0x{o:06X} 0x{v:012X} {near:>5} {total:>6} {mind:>9.0f}{flag}")


if __name__ == "__main__":
    main()
