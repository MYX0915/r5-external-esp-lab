"""find_bone_buffer.py -- hunt for the animated bone matrix buffer by searching
the heap for a coordinate value.

Every bone matrix3x4 stores its translation, and those translations are the
bone world positions, which sit within a couple of metres of the entity
origin. So searching the process heap for an origin coordinate should land
inside the bone array if it is a plain allocation.

The driver's `scan32` walks the whole virtual address space (MEM_COMMIT,
MEM_PRIVATE) looking for one 32-bit value and reports every hit address.
"""

import os
import struct
import subprocess
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch, send

REQ_OUT = r"C:\ProgramData\sc_scan32.txt"


def local_entity():
    for line in open(r"C:\ProgramData\kmaplog.txt",
                     encoding="utf-8", errors="replace"):
        if "feed scan" in line and "local=0x" in line:
            last = line
    v = last.split("local=0x")[1].split()[0]
    return int(v, 16)


def scan32(value):
    try:
        os.remove(REQ_OUT)
    except OSError:
        pass
    t0 = time.time()
    send(f"scan32 0x{value:08X}\r\n")
    deadline = t0 + 120
    while time.time() < deadline:
        time.sleep(0.4)
        if not os.path.exists(REQ_OUT):
            continue
        if os.path.getmtime(REQ_OUT) < t0:
            continue
        txt = open(REQ_OUT, encoding="utf-8", errors="replace").read()
        if "hits=" in txt:
            return txt
    return ""


def main():
    e = local_entity()
    b = read_batch([(e + 0x376C, 12)])[0]
    if not b:
        print("cannot read origin")
        return
    x, y, z = struct.unpack("<3f", b)
    print(f"entity 0x{e:X}")
    print(f"origin ({x:.3f}, {y:.3f}, {z:.3f})")

    for label, val in (("x", x), ("y", y), ("z", z)):
        bits = struct.unpack("<I", struct.pack("<f", val))[0]
        print(f"\n== scan32 for {label} = {val:.3f} (bits 0x{bits:08X}) ==")
        txt = scan32(bits)
        if not txt:
            print("  no response")
            continue
        lines = [l for l in txt.splitlines() if l.startswith("hit=")]
        print(f"  {len(lines)} hits")
        for l in lines[:12]:
            addr = int(l.split("hit=0x")[1].split()[0], 16)
            # is the surrounding data a matrix array?
            blob = read_batch([(addr - 0x30, 0x90)])[0]
            tag = ""
            if blob:
                fl = struct.unpack_from("<36f", blob, 0)
                sane = sum(1 for v in fl if v == v and abs(v) < 1e5)
                tag = f"  sane_floats={sane}/36"
            print(f"    {l}  {tag}")


if __name__ == "__main__":
    main()
