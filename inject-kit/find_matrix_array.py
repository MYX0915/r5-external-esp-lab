"""find_matrix_array.py -- scan the whole entity for a pointer to an array of
matrix3x4 whose translation column forms a skeleton around the entity origin.

A real skeleton array has many entries (30-250) whose translations all sit
within a couple of metres of the entity origin.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

CHUNK = 0x4000


def u64(b, o):
    return struct.unpack_from("<Q", b, o)[0]


def main():
    ent = int(sys.argv[1], 16)
    span = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x4000

    r = read_batch([(ent + 0x376C, 12)])[0]
    org = struct.unpack_from("<3f", r) if r else (0, 0, 0)
    print(f"entity 0x{ent:X} origin=({org[0]:.0f},{org[1]:.0f},{org[2]:.0f})")

    data = b""
    off = 0
    while off < span:
        b = read_batch([(ent + off, min(CHUNK, span - off))])[0]
        if not b:
            break
        data += b
        off += len(b)
    print(f"read 0x{len(data):X}")

    cands = []
    for i in range(0, len(data) - 8, 8):
        p = u64(data, i)
        if 0x10000 < p < 0x7FFFFFFFFFFF and p % 8 == 0:
            cands.append((i, p))
    print(f"pointer candidates: {len(cands)}")

    hits = []
    B = 60
    for s in range(0, len(cands), B):
        batch = cands[s:s + B]
        res = read_batch([(p, 0x400) for _, p in batch])
        for (off_, ptr), blob in zip(batch, res):
            if not blob or len(blob) < 0x60:
                continue
            near = 0
            total = 0
            for k in range(0, len(blob) - 0x30, 0x30):
                vals = struct.unpack_from("<12f", blob, k)
                if any(v != v or abs(v) > 1e6 for v in vals):
                    continue
                total += 1
                tx, ty, tz = vals[3], vals[7], vals[11]
                d = ((tx - org[0]) ** 2 + (ty - org[1]) ** 2 +
                     (tz - org[2]) ** 2) ** 0.5
                if d < 400:
                    near += 1
            if near >= 5 and total >= 5:
                hits.append((off_, ptr, near, total))
        print(f"  probed {min(s + B, len(cands))}/{len(cands)}", end="\r")
    print()

    print(f"\n== candidates with >=5 matrix entries near origin: {len(hits)} ==")
    for off_, ptr, near, total in sorted(hits, key=lambda x: -x[2])[:10]:
        print(f"  entity+0x{off_:04X} -> 0x{ptr:X}  near={near}/{total}")


if __name__ == "__main__":
    main()
