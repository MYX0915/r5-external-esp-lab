"""verify_candidates.py -- strict verification of the scanmat candidates.

The driver filter is deliberately loose (it runs in kernel at 4-byte steps), so
the real work is done here: read every candidate, require all matrices to be
proper rotations, and require the translation bounding box to look like a
character (tall on Z, since Apex is Z-up).
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

CHUNK = 0x4000


def dot(a, b):
    return a[0]*b[0] + a[1]*b[1] + a[2]*b[2]


def is_rot(f, eps=0.02):
    r0, r1, r2 = f[0:3], f[4:7], f[8:11]
    for r in (r0, r1, r2):
        n = dot(r, r)
        if not (0.99*0.99 < n < 1.01*1.01):
            return False
    if abs(dot(r0, r1)) > eps or abs(dot(r0, r2)) > eps or abs(dot(r1, r2)) > eps:
        return False
    return True


def read_all(base, count):
    out = b""
    off = 0
    while off < count * 0x30:
        n = min(CHUNK, count * 0x30 - off)
        b = read_batch([(base + off, n)])[0]
        if not b:
            break
        out += b
        off += len(b)
    return out


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else r"C:\ProgramData\sc_scanmat.txt"
    cands = []
    for line in open(path, encoding="utf-8", errors="replace"):
        if line.startswith("cand="):
            p = line.split()
            addr = int(p[0].split("0x")[1], 16)
            cnt = int(p[1].split("=")[1])
            cands.append((addr, cnt))
    print(f"candidates: {len(cands)}\n")

    good = []
    for addr, cnt in cands:
        cnt = min(cnt, 300)
        blob = read_all(addr, cnt)
        if not blob:
            continue
        n = len(blob) // 0x30
        if n < 20:
            continue
        rots = 0
        ts = []
        for k in range(n):
            f = struct.unpack_from("<12f", blob, k * 0x30)
            if is_rot(f):
                rots += 1
            ts.append((f[3], f[7], f[11]))

        finite = [t for t in ts if all(x == x and abs(x) < 1e6 for x in t)]
        if len(finite) < 20:
            continue
        xs = [t[0] for t in finite]
        ys = [t[1] for t in finite]
        zs = [t[2] for t in finite]
        sx, sy, sz = max(xs)-min(xs), max(ys)-min(ys), max(zs)-min(zs)

        score = rots / n
        tag = ""
        if score > 0.95 and sz > 100 and sz < 300 and sx > 30 and sy > 30:
            tag = "  <== SKELETON?"
            good.append((addr, n, score, sx, sy, sz))
        print(f"  0x{addr:08X} n={n:3d} rot={rots:3d}/{n:<3d} "
              f"span=({sx:8.1f},{sy:8.1f},{sz:8.1f}){tag}")

    print()
    if good:
        for addr, n, score, sx, sy, sz in good:
            print(f"  BEST 0x{addr:X}  n={n}  rot={score*100:.0f}%  "
                  f"span=({sx:.0f},{sy:.0f},{sz:.0f})")
    else:
        print("  no candidate looks like a character skeleton")
        print("\n  最接近的几个（按正交比例排序）:")
        rows = []
        for addr, cnt in cands:
            blob = read_all(addr, min(cnt, 300))
            if not blob:
                continue
            n = len(blob) // 0x30
            if n < 20:
                continue
            rots = sum(1 for k in range(n)
                       if is_rot(struct.unpack_from("<12f", blob, k*0x30)))
            ts = [(struct.unpack_from("<12f", blob, k*0x30)[3],
                   struct.unpack_from("<12f", blob, k*0x30)[7],
                   struct.unpack_from("<12f", blob, k*0x30)[11])
                  for k in range(n)]
            fin = [t for t in ts if all(x == x and abs(x) < 1e6 for x in t)]
            if len(fin) < 20:
                continue
            sx = max(t[0] for t in fin) - min(t[0] for t in fin)
            sy = max(t[1] for t in fin) - min(t[1] for t in fin)
            sz = max(t[2] for t in fin) - min(t[2] for t in fin)
            rows.append((rots/n, addr, n, sx, sy, sz))
        for score, addr, n, sx, sy, sz in sorted(rows, reverse=True)[:6]:
            print(f"    0x{addr:08X} n={n:3d} rot={score*100:5.1f}% "
                  f"span=({sx:8.1f},{sy:8.1f},{sz:8.1f})")


if __name__ == "__main__":
    main()
