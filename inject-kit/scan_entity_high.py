"""scan_entity_high.py -- look for a bone-buffer pointer above 0x8000.

The entity is a CPlayer struct; the animated matrix array is a separate heap
allocation owned by an anim/render sub-object, so the pointer may live past the
first 32 KB. This walks 0x8000..0x40000 in one chunk at a time, records which
chunks are readable, and reports every qword that points into the heap region
where the bone arrays were found.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


def main():
    ent = int(sys.argv[1], 16)
    # heap neighbourhoods where bone arrays were observed
    regions = [(0x40A40000, 0x40A50000), (0x2733C000, 0x2733E000),
               (0x28000000, 0x29000000)]
    print(f"entity 0x{ent:X}")

    readable = []
    for off in range(0x8000, 0x40000, 0x4000):
        b = read_batch([(ent + off, 0x4000)])[0]
        if b:
            readable.append((off, b))
    print(f"readable chunks above 0x8000: {len(readable)} "
          f"({', '.join(hex(o) for o, _ in readable)})")

    if not readable:
        print("nothing readable above 0x8000 -- pointer is not in the main struct")
        return

    total = 0
    for off, b in readable:
        for p in range(0, len(b) - 8, 8):
            v = struct.unpack_from("<Q", b, p)[0]
            if v < 0x10000:
                continue
            for lo, hi in regions:
                if lo <= v < hi:
                    print(f"  entity+0x{off + p:05X} -> 0x{v:X}   (heap hit)")
                    total += 1
                    break
            if total > 40:
                break
        if total > 40:
            break

    # also report any pointer whose target looks like a matrix array
    print("\npointers whose target starts with a unit-length matrix row:")
    found = 0
    for off, b in readable:
        for p in range(0, len(b) - 8, 8):
            v = struct.unpack_from("<Q", b, p)[0]
            if v < 0x10000 or v > 0x7FFFFFFFFFFF:
                continue
            t = read_batch([(v, 12)])[0]
            if not t:
                continue
            f = struct.unpack("<3f", t)
            n = f[0]*f[0] + f[1]*f[1] + f[2]*f[2]
            if 0.95 < n < 1.05:
                second = read_batch([(v + 0x10, 12)])[0]
                if second:
                    g = struct.unpack("<3f", second)
                    m = g[0]*g[0] + g[1]*g[1] + g[2]*g[2]
                    if 0.95 < m < 1.05:
                        print(f"  entity+0x{off + p:05X} -> 0x{v:X}  "
                              f"(two unit rows)")
                        found += 1
            if found > 15:
                return
    if not found:
        print("  none")


if __name__ == "__main__":
    main()
