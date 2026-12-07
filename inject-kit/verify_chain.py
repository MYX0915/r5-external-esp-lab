"""verify_chain.py -- follow entity+0xFD0 -> +0x08 -> studiohdr and report it."""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


def u32(b, o=0):
    return struct.unpack_from("<I", b, o)[0]


def u64(b, o=0):
    return struct.unpack_from("<Q", b, o)[0]


def main():
    ent = int(sys.argv[1], 16)
    print(f"entity 0x{ent:X}")

    blk = read_batch([(ent + 0xFD0, 8)])[0]
    if not blk:
        print("  +0xFD0 unreadable")
        return
    mid = u64(blk)
    print(f"  +0xFD0 = 0x{mid:X}")
    if not (0x10000 < mid < 0x7FFFFFFFFFFF):
        print("  not a pointer")
        return

    m = read_batch([(mid, 0x20)])[0]
    if not m:
        print("  mid unreadable")
        return
    print(f"  mid+0x00 = 0x{u32(m, 0):X}")
    print(f"  mid+0x04 = 0x{u32(m, 4):X}")
    print(f"  mid+0x08 = 0x{u64(m, 8):X}   <- studiohdr")
    print(f"  mid+0x10 = 0x{u64(m, 16):X}")
    print(f"  mid+0x18 = 0x{u64(m, 24):X}")

    hdr = u64(m, 8)
    if not (0x10000 < hdr < 0x7FFFFFFFFFFF):
        print("  hdr is not a pointer")
        return

    hb = read_batch([(hdr, 0x40)])[0]
    if not hb:
        print("  hdr unreadable")
        return
    magic = u32(hb, 0)
    name = hb[0x0C:0x2C].split(b"\0")[0].decode("latin1", "replace")
    print(f"  magic    = 0x{magic:08X}")
    print(f"  name     = {name!r}")
    print(f"  ok" if name else "  name empty")


if __name__ == "__main__":
    main()
