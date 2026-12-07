"""owner_probe.py -- find the stable owner structures behind the transient arrays.

Bone buffers are reallocated constantly, so caching their address is useless.
Section 227 recorded an owner struct:

    owner+0x00  0x200100493F800000
    owner+0x08  current bone array pointer

An owner stays put while its pointer changes, so caching owners is the right
indirection. This script locates an owner by xref-ing a freshly found array and
checks the fingerprint there.
"""

import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
import skel_feed as F
from probe_bones import read_batch, send

XREF_OUT = r"C:\ProgramData\sc_xref.txt"
FINGERPRINT = 0x200100493F800000


def xref(base, size, value, timeout=30):
    try:
        os.remove(XREF_OUT)
    except OSError:
        pass
    t0 = time.time()
    send(f"xref 0x{base:X} 0x{size:X} 0x{value:X}\r\n")
    while time.time() - t0 < timeout:
        time.sleep(0.3)
        try:
            if os.path.exists(XREF_OUT) and os.path.getmtime(XREF_OUT) >= t0:
                txt = open(XREF_OUT, encoding="utf-8", errors="replace").read()
                if "hits=" in txt:
                    return txt
        except OSError:
            pass
    return ""


def hits_of(txt):
    out = []
    for line in txt.splitlines():
        if line.strip().startswith("hit") and "0x" in line:
            try:
                out.append(int(line.split("0x")[-1].strip(), 16))
            except ValueError:
                pass
    return out


def main():
    arrays = F.scan_arrays()
    if not arrays:
        print("no arrays found")
        return
    a = sorted(arrays)[0]
    print(f"array 0x{a:X} yaw={arrays[a]:.1f}")

    for lo in (0x40000000, 0x44000000, 0x48000000, 0x4C000000):
        txt = xref(lo, 0x4000000, a)
        hs = hits_of(txt)
        print(f"  xref 0x{lo:X}+64MB -> {len(hs)} hits")
        for h in hs[:12]:
            owner = h - 8
            blob = read_batch([(owner, 0x40)])[0]
            if not blob:
                continue
            fp, ptr = struct.unpack_from("<QQ", blob, 0)
            tag = "FINGERPRINT OK" if fp == FINGERPRINT else ""
            print(f"    owner 0x{owner:X}  +0x00=0x{fp:016X} +0x08=0x{ptr:X} "
                  f"{tag}")


if __name__ == "__main__":
    main()
