"""follow_model.py -- follow entity+0xFD0 -> +0x08 and look for a model header."""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

POINTERS = [
    ("local  fd0+08", 0x72E965C0),
    ("dummie fd0+08", 0x13D2A0E00),
]


def hexdump(b, base=0, limit=0x100):
    out = []
    for i in range(0, min(len(b), limit), 16):
        chunk = b[i:i + 16]
        hx = " ".join(f"{c:02x}" for c in chunk)
        asc = "".join(chr(c) if 32 <= c < 127 else "." for c in chunk)
        out.append(f"  +0x{base + i:03X}  {hx:<48} {asc}")
    return out


def main():
    # first re-read the 0xFD0 targets and their +8
    ents = [("local", 0x1886DDBE0), ("dummie1", 0x1A7F3AF30),
            ("dummie2", 0x1720DC900), ("dummie3", 0x0298D1240)]
    fd0 = read_batch([(e + 0xFD0, 8) for _, e in ents])
    ptrs = [struct.unpack_from("<Q", b)[0] for b in fd0 if b]
    print("0xFD0 targets:", [hex(p) for p in ptrs])

    heads = read_batch([(p, 0x40) for p in ptrs])
    for p, b in zip(ptrs, heads):
        if not b:
            continue
        f0 = struct.unpack_from("<I", b, 0)[0]
        f4 = struct.unpack_from("<I", b, 4)[0]
        f8 = struct.unpack_from("<Q", b, 8)[0]
        f10 = struct.unpack_from("<Q", b, 16)[0]
        f18 = struct.unpack_from("<Q", b, 24)[0]
        print(f"  0x{p:X}: [0]=0x{f0:X} [4]=0x{f4:X} [8]=0x{f8:X} "
              f"[10]=0x{f10:X} [18]=0x{f18:X}")

    # follow +8 of the first two
    targets = []
    for p, b in zip(ptrs, heads):
        if b:
            v = struct.unpack_from("<Q", b, 8)[0]
            if 0x10000 < v < 0x7FFFFFFFFFFF:
                targets.append((p, v))

    if not targets:
        print("no usable +8 pointers")
        return

    print("\nfollowing +0x08:")
    blobs = read_batch([(v, 0x100) for _, v in targets])
    for (p, v), b in zip(targets, blobs):
        print(f"\n  from 0xFD0 target 0x{p:X} -> +8 = 0x{v:X}")
        if not b:
            print("    unreadable")
            continue
        magic = struct.unpack_from("<I", b, 0)[0]
        tag = "IDST" if magic == 0x54534448 else "----"
        print(f"    magic 0x{magic:08X} {tag}")
        # try the standard source layout
        for name, off in (("version", 4), ("checksum", 8), ("length", 0x4C),
                          ("numbones", 0x9C), ("boneindex", 0xA0)):
            if off + 4 <= len(b):
                v32 = struct.unpack_from("<I", b, off)[0]
                print(f"    +0x{off:02X} {name:10s} = 0x{v32:X} ({v32})")
        nm = b[0x0C:0x4C].split(b"\0")[0]
        print(f"    name = {nm!r}")
        for line in hexdump(b, 0, 0x80):
            print(line)


if __name__ == "__main__":
    main()

