"""score_cands.py -- judge every scanmat candidate as a real humanoid skeleton.

The loose scanmat filter let through arrays whose bbox is nearly cubic, which
cannot be a skeleton. A real character skeleton in model space must be:
  * dominated by the vertical axis (height well above width and depth)
  * about one character tall in world units
  * two lateral clusters near the bottom (the two feet)

usage: python score_cands.py [scanmat_file]
"""

import struct
import sys

import numpy as np

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

STEPS = 0x30
MAXB = 170


def load(addr):
    blob = read_batch([(addr, STEPS * MAXB)])[0]
    if not blob:
        return []
    out = []
    for k in range(len(blob) // STEPS):
        f = struct.unpack_from("<12f", blob, k * STEPS)
        r0, r1, r2 = np.array(f[0:3]), np.array(f[4:7]), np.array(f[8:11])
        ok = all(0.85 < np.linalg.norm(r) < 1.15 for r in (r0, r1, r2))
        t = (f[3], f[7], f[11])
        if ok and all(x == x and abs(x) < 1e6 for x in t):
            out.append(t)
        elif out:
            break
    return out


def judge(ts):
    a = np.array(ts)
    z = a[:, 2]
    z0, z1 = np.percentile(z, 2), np.percentile(z, 98)
    h = z1 - z0
    if h <= 0:
        return None
    zc = (z - z0) / h
    body = a[(zc > 0.05) & (zc < 0.95)]
    if len(body) < 20:
        return None
    wx = body[:, 0].max() - body[:, 0].min()
    wy = body[:, 1].max() - body[:, 1].min()

    feet = a[zc < 0.12]
    split = None
    if len(feet) >= 2:
        axis = 0 if wx > wy else 1
        v = np.sort(feet[:, axis])
        gaps = np.diff(v)
        split = float(gaps.max()) if len(gaps) else 0.0

    return dict(n=len(ts), h=h, wx=wx, wy=wy, feet=len(feet), split=split)


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else r"C:\ProgramData\sc_scanmat.txt"
    cands = []
    for line in open(path, encoding="utf-8", errors="replace"):
        if line.startswith("cand="):
            p = line.split()
            cands.append(int(p[0].split("0x")[1], 16))
    print(f"{len(cands)} candidates\n")
    rows = []
    for a in cands:
        ts = load(a)
        r = judge(ts) if ts else None
        if not r:
            continue
        # humanoid: height dominant and plausible, feet split in two
        score = 0
        if 50 <= r["h"] <= 100:
            score += 2
        if r["h"] > 1.5 * max(r["wx"], r["wy"]):
            score += 2
        if 10 <= r["wx"] <= 60 and 10 <= r["wy"] <= 60:
            score += 1
        if r["split"] and r["split"] > 6:
            score += 2
        rows.append((score, a, r))
    rows.sort(key=lambda x: -x[0])
    print(f"{'addr':>12} {'n':>4} {'h':>6} {'wx':>6} {'wy':>6} {'feet':>5} "
          f"{'split':>6}  score")
    for score, a, r in rows:
        print(f"0x{a:010X} {r['n']:4d} {r['h']:6.1f} {r['wx']:6.1f} "
              f"{r['wy']:6.1f} {r['feet']:5d} "
              f"{(r['split'] if r['split'] is not None else -1):6.1f}  {score}"
              + ("   <== SKELETON" if score >= 6 else ""))


if __name__ == "__main__":
    main()
