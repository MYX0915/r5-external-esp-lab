"""owner_hunt.py -- enumerate every bone-array owner via the 8-byte fingerprint.

Section 227 found ~34 structures shaped like

    owner+0x00  0x200100493F800000
    owner+0x08  bone array pointer

One findstr pass over the whole address space (about 110 s) locates every
instance; each hit's +0x08 is then validated as a skeleton array. This is how
coverage is supposed to be fixed: scanmat only surfaces a couple of arrays,
because most candidate blocks are zero padding.
"""

import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
import skel_feed as F
from probe_bones import read_batch, send

OUT = r"C:\ProgramData\sc_findstr.txt"
FINGERPRINT_HEX = "0000803f49000120"      # little endian 0x200100493F800000
STEPS = 0x30


def run_findstr(timeout=260):
    try:
        os.remove(OUT)
    except OSError:
        pass
    t0 = time.time()
    send(f"findstr 0x{FINGERPRINT_HEX}\r\n")
    while time.time() - t0 < timeout:
        time.sleep(2.0)
        try:
            if os.path.exists(OUT) and os.path.getmtime(OUT) >= t0:
                txt = open(OUT, encoding="utf-8", errors="replace").read()
                if "hits=" in txt:
                    return txt
        except OSError:
            pass
    return ""


def main():
    print("scanning whole address space (this takes ~2 minutes) ...")
    txt = run_findstr()
    if not txt:
        print("no response")
        return
    hits = []
    for line in txt.splitlines():
        if "hit" in line and "0x" in line:
            try:
                hits.append(int(line.split("0x")[-1].strip(), 16))
            except ValueError:
                pass
    print(f"fingerprint hits: {len(hits)}")

    arrays = {}
    probes = read_batch([(h + 8, 8) for h in hits])
    cands = []
    for h, blob in zip(hits, probes):
        if not blob:
            continue
        p = struct.unpack("<Q", blob)[0]
        if 0x10000 < p < 0x7FFFFFFFFFFF and p % 0x10 == 0:
            cands.append((h, p))
    print(f"  {len(cands)} look like owner->array")

    blobs = read_batch([(p - STEPS * 4, STEPS * 60) for _, p in cands])
    for (owner, p), blob in zip(cands, blobs):
        if not blob:
            continue
        base = p - STEPS * 4
        found = F.arrays_in_block(base, blob)
        for addr, yaw in found.items():
            arrays[addr] = yaw
            print(f"  owner 0x{owner:X}  array 0x{addr:X}  yaw={yaw:.1f}")

    print(f"\nunique skeleton arrays: {len(arrays)}")
    for a, y in sorted(arrays.items()):
        print(f"  0x{a:08X}  yaw={y:6.1f}")


if __name__ == "__main__":
    main()
