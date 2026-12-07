"""probe_bone_ptr.py -- find the per-entity bone matrix array pointer.

Idea from apex-matic (section 226): the entity struct holds a pointer to a
matrix3x4 array and world position = entity_origin + matrix translation.

Sections 226.7 says 0xDE8 and 0xDF8 were never tried. This script sweeps the
whole plausible range (0x960..0x1020) for every entity and reports which
qword points at something that looks like a rotation matrix array, plus
whether the translations are world space (near the entity) or model space
(near zero, small).

usage:  python probe_bone_ptr.py            # all entities found in shm
        python probe_bone_ptr.py 0xADDR...  # single entity
"""

import ctypes
import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities
import ctypes.wintypes as wt

STEPS = 0x30
MAXB = 12


def norm(v):
    return math.sqrt(v[0]*v[0] + v[1]*v[1] + v[2]*v[2])


def dot(a, b):
    return a[0]*b[0] + a[1]*b[1] + a[2]*b[2]


def mat_quality(blob):
    """count consecutive plausible matrix3x4 entries at the start of blob"""
    n = 0
    while (n + 1) * STEPS <= len(blob):
        f = struct.unpack_from("<12f", blob, n * STEPS)
        r0, r1, r2 = f[0:3], f[4:7], f[8:11]
        ok = (all(0.85 < norm(r) < 1.15 for r in (r0, r1, r2))
              and abs(dot(r0, r1)) < 0.2 and abs(dot(r0, r2)) < 0.2
              and abs(dot(r1, r2)) < 0.2)
        if not ok:
            break
        n += 1
    return n


def translations(blob, n):
    out = []
    for k in range(n):
        f = struct.unpack_from("<12f", blob, k * STEPS)
        out.append((f[3], f[7], f[11]))
    return out


def entity_list():
    h, base = open_shm()
    if not base:
        return []
    try:
        cam, ang, ents = read_entities(base)
    finally:
        ctypes.WinDLL("kernel32").UnmapViewOfFile(ctypes.c_void_p(base))
        ctypes.WinDLL("kernel32").CloseHandle(ctypes.c_void_p(h))
    return ents


def probe(ent):
    addr = ent["inst"] if ent else 0
    if not addr:
        return
    print(f"\n===== entity 0x{addr:X}  {ent['name']!r}  pos={ent['pos']} =====")
    span_start, span_len = 0x940, 0x700
    blob = read_batch([(addr + span_start, span_len)])[0]
    if not blob:
        print("  entity unreadable")
        return
    cands = []
    for i in range(0, len(blob) - 8, 8):
        p = struct.unpack_from("<Q", blob, i)[0]
        if 0x10000 < p < 0x7FFFFFFFFFFF and p % 0x10 == 0:
            cands.append((span_start + i, p))
    if not cands:
        print("  no pointer candidates")
        return
    print(f"  {len(cands)} pointer candidates in 0x{span_start:X}.."
          f"0x{span_start+span_len:X}, probing as matrix arrays")

    heads = read_batch([(p, STEPS * MAXB) for _, p in cands])
    for (off, p), t in zip(cands, heads):
        if not t or len(t) < STEPS * 2:
            continue
        n = mat_quality(t)
        if n < 2:
            continue
        tr = translations(t, n)
        xs = [v[0] for v in tr]
        ys = [v[1] for v in tr]
        zs = [v[2] for v in tr]
        span = (max(xs)-min(xs), max(ys)-min(ys), max(zs)-min(zs))
        ex, ey, ez = ent["pos"]
        d = min(math.dist(v, (ex, ey, ez)) for v in tr)
        world = "WORLD" if d < 250.0 else "model"
        print(f"  entity+0x{off:04X} -> 0x{p:X}  mats={n}  span=({span[0]:.1f},"
              f"{span[1]:.1f},{span[2]:.1f})  t0=({tr[0][0]:.1f},{tr[0][1]:.1f},"
              f"{tr[0][2]:.1f})  min_dist_to_origin={d:.1f}  <== {world}")


def main():
    ents = entity_list()
    if len(sys.argv) > 1:
        addr = int(sys.argv[1], 16)
        ents = [{"inst": addr, "pos": struct.unpack(
            "<3f", read_batch([(addr + 0x376C, 12)])[0] or b"\0"*12),
            "name": "arg"}]
    if not ents:
        print("no entities (shm stale or game not in a match)")
        return
    print(f"entities: {len(ents)}")
    for e in ents[:8]:
        probe(e)


if __name__ == "__main__":
    main()
