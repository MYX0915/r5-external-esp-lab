"""array_map.py -- where do the bone arrays live, and how many are near each other?

Reads a wide window around every scanmat candidate and lists every skeleton
array found, so the layout (pool with fixed stride, or scattered allocations)
becomes visible. That decides how coverage is fixed: walk the pool, or scan a
region.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
import skel_feed as F
from probe_bones import read_batch

WIN = 0x200000       # window to inspect around each candidate
CHUNK = 0x40000      # one rdm op; reading across unmapped pages fails whole-op
OVERLAP = 0x1000     # so arrays straddling a chunk edge are still seen


def read_chunks(lo, size):
    out = []
    a = lo
    end = lo + size
    while a < end:
        n = min(CHUNK, end - a)
        b = read_batch([(a, n)])[0]
        if b:
            out.append((a, b))
        a += max(1, n - OVERLAP)
    return out


def main():
    path = r"C:\ProgramData\sc_scanmat.txt"
    cands = [int(l.split()[0].split("0x")[1], 16)
             for l in open(path, encoding="utf-8", errors="replace")
             if l.startswith("cand=")]
    arrays = {}
    for base in cands:
        lo = max(0, base - WIN // 2)
        found = {}
        chunks = read_chunks(lo, WIN)
        for a, blob in chunks:
            found.update(F.arrays_in_block(a, blob))
        if found:
            print(f"  around 0x{base:08X} ({len(chunks)} readable chunks):")
            for a, y in sorted(found.items()):
                print(f"    0x{a:08X}  yaw={y:6.1f}")
        arrays.update(found)
    print(f"\n{len(arrays)} unique arrays")
    addrs = sorted(arrays)
    for i in range(1, len(addrs)):
        print(f"  gap 0x{addrs[i]:08X} - 0x{addrs[i-1]:08X} = "
              f"0x{addrs[i]-addrs[i-1]:X} ({addrs[i]-addrs[i-1]})")


if __name__ == "__main__":
    main()
