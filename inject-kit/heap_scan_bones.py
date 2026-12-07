"""heap_scan_bones.py -- find the animated bone matrix buffer without a debugger.

The animation evaluator writes matrix3x4 entries into a short-lived heap
buffer every tick. Debuggers cannot attach (anti-cheat), so instead scan the
heap region around the entity for a run of 3x4 matrices whose 3x3 part is
orthonormal and whose translation sits near the entity origin. That signature
is essentially unique to a skeleton.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

CHUNK = 0x4000


def loadable(a, n):
    b = read_batch([(a, n)], timeout=2.5, tries=1)[0]
    return b


def ortho(vals):
    """vals: 12 floats of a matrix3x4. Check the 3x3 part is near orthonormal."""
    r0 = vals[0:3]
    r1 = vals[4:7]
    r2 = vals[8:11]
    def dot(a, b):
        return a[0]*b[0] + a[1]*b[1] + a[2]*b[2]
    def norm(a):
        return dot(a, a) ** 0.5
    n0, n1, n2 = norm(r0), norm(r1), norm(r2)
    if not (0.8 < n0 < 1.25 and 0.8 < n1 < 1.25 and 0.8 < n2 < 1.25):
        return False
    if abs(dot(r0, r1)) > 0.25 or abs(dot(r0, r2)) > 0.25 or abs(dot(r1, r2)) > 0.25:
        return False
    return True


def scan(start, size, org, maxd=250.0):
    found = []
    off = 0
    while off < size:
        n = min(CHUNK, size - off)
        b = loadable(start + off, n)
        if b:
            for k in range(0, len(b) - 0x30, 4):
                vals = struct.unpack_from("<12f", b, k)
                if any(v != v or abs(v) > 1e6 for v in vals):
                    continue
                tx, ty, tz = vals[3], vals[7], vals[11]
                d = ((tx-org[0])**2 + (ty-org[1])**2 + (tz-org[2])**2) ** 0.5
                if d > maxd:
                    continue
                if not ortho(vals):
                    continue
                found.append((start + off + k, d, (tx, ty, tz)))
        off += len(b) if b else CHUNK
        if off % 0x40000 == 0:
            print(f"  scanned 0x{off:X}/0x{size:X}  hits={len(found)}", end="\r")
    print()
    return found


def main():
    ent = int(sys.argv[1], 16)
    radius = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x80000

    r = read_batch([(ent + 0x376C, 12)])[0]
    if not r:
        print("cannot read origin")
        return
    org = struct.unpack_from("<3f", r)
    print(f"entity 0x{ent:X} origin=({org[0]:.1f},{org[1]:.1f},{org[2]:.1f})")
    print(f"scan radius 0x{radius:X} around it")

    start = max(0x10000, ent - radius)
    size = radius * 2
    hits = scan(start, size, org)
    print(f"\n== matrix-like entries near origin: {len(hits)} ==")

    # cluster by proximity (a skeleton is a run of 0x30-stride hits)
    hits.sort()
    clusters = []
    cur = []
    for h in hits:
        if cur and h[0] - cur[-1][0] > 0x200:
            if len(cur) >= 4:
                clusters.append(cur)
            cur = []
        cur.append(h)
    if len(cur) >= 4:
        clusters.append(cur)

    print(f"clusters (>=4 consecutive): {len(clusters)}")
    for c in clusters[:6]:
        print(f"  base 0x{c[0][0]:X}  entries={len(c)}  "
              f"span=0x{c[-1][0]-c[0][0]:X}  "
              f"first t=({c[0][2][0]:.0f},{c[0][2][1]:.0f},{c[0][2][2]:.0f})")


if __name__ == "__main__":
    main()
