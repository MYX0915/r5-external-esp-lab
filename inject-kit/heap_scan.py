"""heap_scan.py -- find every bone array by scanning an address range ourselves.

The driver's scanmat stops after 24 candidates (see mdump.c: `found < 24`) and
most of those are zero-padding blocks, so arrays living later in the address
space are never reported. That cap cannot be changed without remapping the
driver, but the range can be scanned from userland with rdm in large chunks.

usage: python heap_scan.py [lo] [hi]
"""

import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
import skel_feed as F
from probe_bones import read_batch

CHUNK = 0x200000       # 2 MB per rdm op
OVERLAP = 0x2000       # arrays straddling a chunk edge


def scan_range(lo, hi, verbose=True):
    arrays = {}
    a = lo
    reads = fails = 0
    t0 = time.time()
    while a < hi:
        n = min(CHUNK, hi - a)
        if n <= OVERLAP:
            break
        blob = read_batch([(a, n)], timeout=3.0)[0]
        reads += 1
        if blob:
            arrays.update(F.arrays_in_block(a, blob))
        else:
            fails += 1
        a += n - OVERLAP
        if verbose and reads % 32 == 0:
            print(f"  0x{a:08X}  reads={reads} fails={fails} "
                  f"arrays={len(arrays)} {time.time() - t0:.1f}s", flush=True)
    if verbose:
        print(f"  done 0x{lo:X}..0x{hi:X} reads={reads} fails={fails} "
              f"{time.time() - t0:.1f}s  arrays={len(arrays)}")
    return arrays


def main():
    lo = int(sys.argv[1], 16) if len(sys.argv) > 1 else 0x20000000
    hi = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x40000000
    got = scan_range(lo, hi)
    print(f"\n{len(got)} arrays")
    for a, y in sorted(got.items()):
        print(f"  0x{a:08X}  yaw={y:6.1f}")


if __name__ == "__main__":
    main()
