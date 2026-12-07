"""stick_figure.py -- build a stick-figure skeleton from bone positions alone.

Fingers and toes are dense clusters of short bones, so they show up in the
minimum spanning tree as leaves with very short edges. Pruning those leaves
repeatedly leaves the trunk and limbs, which is exactly the stick figure we
want. No studiohdr parsing is involved.

Steps:
  1. dedupe bones that sit on top of each other
  2. pick the pelvis: closest to the centroid, in the middle of the height range
  3. Prim MST from the pelvis
  4. repeatedly drop leaf edges shorter than PRUNE
"""

import math
import struct
import sys

BONE_ADDR = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x2733CFC0
PRUNE = float(sys.argv[3]) if len(sys.argv) > 3 else 12.0


def dedupe(pts, eps=1.5):
    out = []
    for p in pts:
        if all((p[0]-q[0])**2 + (p[1]-q[1])**2 + (p[2]-q[2])**2 > eps*eps
               for q in out):
            out.append(p)
    return out


def prim(pts):
    n = len(pts)
    if n == 0:
        return [], []
    cx = sum(p[0] for p in pts) / n
    cy = sum(p[1] for p in pts) / n
    cz = sum(p[2] for p in pts) / n
    zs = sorted(p[2] for p in pts)
    mid = (zs[0] + zs[-1]) / 2
    # pelvis: nearest to centroid among bones in the middle third of the height
    lo, hi = zs[0] + (zs[-1]-zs[0]) * 0.35, zs[0] + (zs[-1]-zs[0]) * 0.65
    cand = [i for i, p in enumerate(pts) if lo <= p[2] <= hi] or list(range(n))
    root = min(cand, key=lambda i: (pts[i][0]-cx)**2 + (pts[i][1]-cy)**2
               + (pts[i][2]-mid)**2)

    INF = float("inf")
    dist = [INF]*n
    parent = [-1]*n
    seen = [False]*n
    dist[root] = 0.0
    for _ in range(n):
        u = -1
        for i in range(n):
            if not seen[i] and (u < 0 or dist[i] < dist[u]):
                u = i
        if u < 0 or dist[u] == INF:
            break
        seen[u] = True
        for v in range(n):
            if seen[v]:
                continue
            d = math.dist(pts[u], pts[v])
            if d < dist[v]:
                dist[v] = d
                parent[v] = u
    return parent, root


def prune(pts, parent, root, thr):
    """repeatedly drop leaf edges shorter than thr"""
    n = len(pts)
    alive = [True]*n
    kids = [[] for _ in range(n)]
    for i, p in enumerate(parent):
        if p >= 0:
            kids[p].append(i)
    changed = True
    while changed:
        changed = False
        for i in range(n):
            if not alive[i] or i == root:
                continue
            if not any(alive[k] for k in kids[i]):
                p = parent[i]
                if p >= 0 and math.dist(pts[i], pts[p]) < thr:
                    alive[i] = False
                    changed = True
    return alive


def main():
    sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
    from probe_bones import read_batch
    blob = read_batch([(BONE_ADDR, 0x30*140)])[0]
    if not blob:
        print(f"  cannot read 0x{BONE_ADDR:X}")
        return
    pts = []
    for k in range(len(blob)//0x30):
        f = struct.unpack_from("<12f", blob, k*0x30)
        t = (f[3], f[7], f[11])
        if all(x == x and abs(x) < 1e5 for x in t):
            pts.append(t)
    print(f"  bones read: {len(pts)}")
    pts = dedupe(pts)
    print(f"  after dedupe: {len(pts)}")

    parent, root = prim(pts)
    alive = prune(pts, parent, root, PRUNE)
    edges = [(i, parent[i]) for i in range(len(pts))
             if alive[i] and parent[i] >= 0 and alive[parent[i]]]
    print(f"  root index {root} at {tuple(round(x,1) for x in pts[root])}")
    print(f"  edges after pruning (thr={PRUNE}): {len(edges)}")
    for i, p in edges[:30]:
        d = math.dist(pts[i], pts[p])
        print(f"    {i:3d} -> {p:3d}   len {d:6.1f}   "
              f"{tuple(round(x,1) for x in pts[i])}")
    print(f"  ... total {len(edges)} edges")
    with open(r"obj\stick_edges.txt", "w") as f:
        f.write(f"{len(pts)}\n")
        for p in pts:
            f.write(f"{p[0]} {p[1]} {p[2]}\n")
        for i, p in edges:
            f.write(f"E {i} {p}\n")


if __name__ == "__main__":
    main()
