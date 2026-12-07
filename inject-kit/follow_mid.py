"""follow_mid.py -- follow the extra pointers inside the entity+0xFD0 structure
and look for a bone matrix array (matrix3x4 with translation near the entity).
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


def u64(b, o=0):
    return struct.unpack_from("<Q", b, o)[0]


def main():
    ent = int(sys.argv[1], 16) if len(sys.argv) > 1 else 0x1A2B53CD0
    px, py, pz = (-11478.4, 385.6, 1642.0)
    if len(sys.argv) > 4:
        px, py, pz = (float(sys.argv[2]), float(sys.argv[3]),
                      float(sys.argv[4]))

    r = read_batch([(ent + 0xFD0, 8), (ent + 0x376C, 12)])[0:2]
    mid = u64(r[0]) if r[0] else 0
    org = struct.unpack_from("<3f", r[1]) if r[1] else (px, py, pz)
    print(f"entity 0x{ent:X}  mid=0x{mid:X}  origin=({org[0]:.0f},"
          f"{org[1]:.0f},{org[2]:.0f})")
    if not mid:
        return

    m = read_batch([(mid, 0x40)])[0]
    if not m:
        print("mid unreadable")
        return
    ptrs = []
    for off in range(0, 0x40, 8):
        v = u64(m, off)
        tag = ""
        if 0x10000 < v < 0x7FFFFFFFFFFF:
            ptrs.append((off, v))
            tag = "ptr"
        print(f"  mid+0x{off:02X} = 0x{v:X}  {tag}")

    for off, v in ptrs:
        blob = read_batch([(v, 0x40)])[0]
        if not blob:
            print(f"\n  mid+0x{off:02X} -> 0x{v:X}  unreadable")
            continue
        ints = struct.unpack_from("<8I", blob, 0)
        print(f"\n  mid+0x{off:02X} -> 0x{v:X}")
        print(f"    u32: {[hex(x) for x in ints]}")
        fl = struct.unpack_from("<8f", blob, 0)
        print(f"    f32: {[round(x, 3) for x in fl]}")

        # does it look like the start of a bone matrix array?
        big = read_batch([(v, 0x300)])[0]
        if not big:
            continue
        hit = 0
        for k in range(0, 0x300 - 0x30, 0x10):
            vals = struct.unpack_from("<12f", big, k)
            if any(x != x or abs(x) > 1e5 for x in vals):
                continue
            tx, ty, tz = vals[3], vals[7], vals[11]
            d = ((tx - org[0]) ** 2 + (ty - org[1]) ** 2 +
                 (tz - org[2]) ** 2) ** 0.5
            if d < 400:
                hit += 1
        print(f"    matrix-like entries near origin in first 0x300: {hit}")


if __name__ == "__main__":
    main()
