"""sample_forcebone.py -- decide what entity+0xDE8 actually is.

Two cheap questions decide whether the "heap id << 32 | offset" reading holds:

  1. does the high 32 bits ever change?  A heap/segment id would vary with the
     allocation segment; a constant value looks like the high half of a base
     address instead.
  2. is the low 32 bits structured?  If the values are slot offsets, they should
     be spaced by a constant (bone array size 0x30*46 = 0x870, or a struct
     stride), and multiples of 0x30 show up if they index matrix3x4 entries.

usage: python sample_forcebone.py [seconds]
"""

import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

import ctypes

k32 = ctypes.WinDLL("kernel32")
OFF = 0xDE8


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


def main():
    secs = float(sys.argv[1]) if len(sys.argv) > 1 else 60.0
    hist = {}
    t0 = time.time()
    samples = 0
    print(f"sampling +0x{OFF:X} for {secs:.0f}s at 5 Hz ...", flush=True)
    while time.time() - t0 < secs:
        ps = players()
        if not ps:
            time.sleep(0.2)
            continue
        res = read_batch([(e["inst"] + OFF, 8) for e in ps], timeout=1.5)
        now = time.time() - t0
        samples += 1
        for e, b in zip(ps, res):
            if not b:
                continue
            v = struct.unpack("<Q", b)[0]
            hist.setdefault(e["inst"], []).append((now, v))
        time.sleep(0.2)

    print(f"samples={samples}\n")
    highs = set()
    for inst, seq in hist.items():
        vals = [v for _, v in seq]
        uniq = sorted(set(vals))
        hi = {v >> 32 for v in vals}
        highs |= hi
        lo = sorted({v & 0xFFFFFFFF for v in vals})
        print(f"0x{inst:X}  samples={len(vals)}  distinct={len(uniq)}")
        print(f"   high32 set : {[hex(h) for h in sorted(hi)]}")
        print(f"   low32 set  : {[hex(x) for x in lo[:6]]}"
              f"{' ...' if len(lo) > 6 else ''}  (n={len(lo)})")
        if len(lo) > 1:
            gaps = [b - a for a, b in zip(lo, lo[1:])]
            print(f"   low32 gaps : {[hex(g) for g in gaps[:6]]}")
            print(f"   all gaps %0x30==0 : {all(g % 0x30 == 0 for g in gaps)}"
                  f"   all gaps %0x870==0 : {all(g % 0x870 == 0 for g in gaps)}")

    print(f"\nall high32 seen: {[hex(h) for h in sorted(highs)]}")
    print(f"high32 constant across all entities/samples: {len(highs) == 1}")

    # 低 32 位在空间上是否与实体索引线性相关
    base = None
    print("\nlow32 vs entity index (sorted by low32):")
    items = sorted(((v[-1] & 0xFFFFFFFF), hex(i)) for i, v in
                   ((i, s) for i, s in hist.items() if s))
    for lo, i in items:
        print(f"   {i}  low32=0x{lo:08X}")


if __name__ == "__main__":
    main()
