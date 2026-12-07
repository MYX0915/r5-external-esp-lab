"""fingerprint_hunt.py -- two cheap tests for the packed 0xDE8 reference.

A. monotonicity: sort the entities by instance (roughly creation order) and look
   at their low32.  Monotone -> slot allocation; scrambled -> pool/hash.
B. relative-offset fingerprint: the seven low32 values differ by a fixed set of
   small gaps, all 8-byte aligned.  If the same layout exists in readable memory
   (a copy of that shared structure), scanning for "seven plausible pointers at
   exactly those relative offsets" finds it.  That is a bounded search, unlike
   enumerating candidate segment bases.
"""

import struct
import sys

import numpy as np

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

import ctypes

k32 = ctypes.WinDLL("kernel32")
OFF = 0xDE8
CHUNK = 0x80000
MODLO, MODHI = 0x7FF000000000, 0x800000000000
WINDOWS = [(0x28000000, 0x2C000000),
           (0x46000000, 0x4A000000),
           (0x1AA000000, 0x1AB00000)]


def players():
    h, shm = open_shm()
    if not shm:
        return []
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    return [e for e in ents if e["name"] and
            not e["name"].startswith("prop") and e["hp"] > 0]


def part_a():
    ps = players()
    res = read_batch([(e["inst"] + OFF, 8) for e in ps], timeout=1.5)
    rows = []
    for e, b in zip(ps, res):
        if not b:
            continue
        v = struct.unpack("<Q", b)[0]
        rows.append((e["inst"], v >> 32, v & 0xFFFFFFFF))
    rows.sort()
    print("A. monotonicity (sorted by instance = creation order)")
    print(f"   {'instance':>14} {'high32':>8} {'low32':>10}")
    for inst, hi, lo in rows:
        print(f"   0x{inst:012X}   0x{hi:04X}   0x{lo:08X}")
    los = [r[2] for r in rows]
    print(f"   monotone increasing: {all(b >= a for a, b in zip(los, los[1:]))}")
    print(f"   span: 0x{max(los) - min(los):X}")
    return [r[2] for r in rows]


def part_b(low32s):
    rel = sorted(set(l - min(low32s) for l in low32s))
    print(f"\nB. fingerprint with relative offsets "
          f"{[hex(r) for r in rel]}")
    rel_idx = [r // 8 for r in rel]
    span = rel[-1]
    hits = 0
    for lo, hi in WINDOWS:
        a = lo
        while a < hi:
            n = min(CHUNK, hi - a)
            if n <= span + 8:
                break
            blob = read_batch([(a, n)], timeout=2.0)[0]
            if blob:
                v = np.frombuffer(blob, dtype=np.uint64)
                m = len(v) - rel_idx[-1]
                if m > 0:
                    cnt = np.zeros(m, dtype=np.int16)
                    for k in rel_idx:
                        seg = v[k:k + m]
                        ok = (seg > 0x10000) & (seg < 0x7FFFFFFFFFFF)
                        ok &= ~((seg >= MODLO) & (seg < MODHI))
                        cnt += ok
                    idx = np.where(cnt >= 5)[0]
                    for i in idx[:8]:
                        vals = [int(v[i + k]) for k in rel_idx]
                        print(f"   hit at 0x{a + i * 8:X}  "
                              f"base_candidate=0x{a + i * 8 - rel[0]:X}")
                        print(f"      {[hex(x) for x in vals]}")
                        hits += 1
            a += n - span - 8
        print(f"   window 0x{lo:X}..0x{hi:X} done, hits so far {hits}",
              flush=True)
    print(f"\n   total hits: {hits}")


def main():
    lows = part_a()
    if len(lows) >= 3:
        part_b(lows)


if __name__ == "__main__":
    main()
