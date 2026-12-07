"""bone_scan16.py -- locate the Apex bone array inside the model header.

Reads the header in 0x4000 chunks (a single rdm segment larger than that
fails), then looks for the bone-name string table and any regular table that
references it.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

CHUNK = 0x4000
KEY_HINTS = ("hip", "spine", "neck", "head", "clav", "shoulder", "elbow",
             "wrist", "hand", "knee", "ankle", "foot", "pelvis", "thigh",
             "arm", "leg", "root", "camera", "delta", "pov", "start")


def read_range(addr, size):
    out = b""
    off = 0
    while off < size:
        n = min(CHUNK, size - off)
        b = read_batch([(addr + off, n)])[0]
        if not b:
            break
        out += b
        off += len(b)
    return out


def main():
    hdr = int(sys.argv[1], 16) if len(sys.argv) > 1 else None
    if hdr is None:
        print("usage: bone_scan16.py 0x<hdr> [size]")
        return
    size = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x40000

    data = read_range(hdr, size)
    print(f"hdr 0x{hdr:X}  read 0x{len(data):X} of 0x{size:X}")
    if len(data) < 0x200:
        print("too little data")
        return

    # ascii runs
    runs = []
    i = 0
    while i < len(data) - 4:
        if 32 <= data[i] < 127:
            j = i
            while j < len(data) and 32 <= data[j] < 127:
                j += 1
            s = data[i:j].decode("latin1")
            if 3 <= len(s) <= 40:
                runs.append((i, s))
            i = j
        else:
            i += 1

    bones = [(o, s) for o, s in runs if "_" in s and
             any(k in s.lower() for k in KEY_HINTS)]
    print(f"\nname-like strings: {len(bones)}")
    for o, s in bones[:36]:
        print(f"  +0x{o:05X}  {s}")

    if not bones:
        return
    offs = {o for o, _ in bones}

    # 2-byte references
    refs16 = {}
    for p in range(0, len(data) - 2, 2):
        v = struct.unpack_from("<H", data, p)[0]
        if v in offs:
            refs16.setdefault(p, v)
    print(f"\n16-bit references: {len(refs16)}")
    if refs16:
        keys = sorted(refs16)
        print(f"  first 16: {[hex(k) for k in keys[:16]]}")
        strides = {}
        for a, b in zip(keys, keys[1:]):
            d = b - a
            if 0x20 <= d <= 0x100:
                strides[d] = strides.get(d, 0) + 1
        top = sorted(strides.items(), key=lambda x: -x[1])[:5]
        if top:
            print(f"  common strides: {[(hex(s), c) for s, c in top]}")

    # 4-byte references
    refs4 = []
    for p in range(0, len(data) - 4, 4):
        v = struct.unpack_from("<I", data, p)[0]
        if v in offs:
            refs4.append((p, v))
    print(f"\n4-byte references: {len(refs4)}")
    for p, v in refs4[:12]:
        nm = data[v:v + 24].split(b"\0")[0]
        print(f"    +0x{p:05X} -> +0x{v:05X}  {nm!r}")

    # if a 4-byte reference table exists, report its stride
    if len(refs4) >= 3:
        strides = {}
        for (a, _), (b, _) in zip(refs4, refs4[1:]):
            d = b - a
            if 0x20 <= d <= 0x100:
                strides[d] = strides.get(d, 0) + 1
        top = sorted(strides.items(), key=lambda x: -x[1])[:5]
        print(f"  common strides: {[(hex(s), c) for s, c in top]}")


if __name__ == "__main__":
    main()
