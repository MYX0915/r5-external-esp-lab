"""hdr_layout.py -- dump the header area and hunt the bone records by name refs"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


def main():
    ent = int(sys.argv[1], 16)
    b = read_batch([(ent + 0xFD0, 8)])[0]
    mid = struct.unpack("<Q", b)[0]
    hdr = struct.unpack_from("<Q", read_batch([(mid, 0x20)])[0], 8)[0]
    blob = read_batch([(hdr, 0x8000)])[0]
    print(f"studiohdr 0x{hdr:X}  read {len(blob)}")

    print("\n== header 0x00..0x180 ==")
    for o in range(0, 0x180, 0x10):
        row = blob[o:o + 0x10]
        ints = struct.unpack_from("<4i", row, 0)
        asc = "".join(chr(c) if 32 <= c < 127 else "." for c in row)
        print(f"  +0x{o:03X} {ints[0]:11d} {ints[1]:11d} {ints[2]:11d} "
              f"{ints[3]:11d}  |{asc}|")

    print("\n== string anchors ==")
    anchors = {}
    for want in (b"def_c_hip", b"def_c_spineA", b"def_c_head", b"def_c_neck"):
        i = blob.find(want)
        print(f"  {want!r:16s} at blob+0x{i:X}" if i >= 0 else f"  {want!r} NOT FOUND")
        if i >= 0:
            anchors[want] = i

    # a bone record holds its name index; look for u16/u32 values equal to the
    # anchor offset, then check the surrounding records for a regular stride
    if b"def_c_hip" in anchors:
        a = anchors[b"def_c_hip"]
        print(f"\n== references to name offset 0x{a:X} (as u32) ==")
        for o in range(0, len(blob) - 4, 4):
            if struct.unpack_from("<I", blob, o)[0] == a:
                print(f"  blob+0x{o:05X}  ctx: ", end="")
                print(struct.unpack_from("<6i", blob, o - 8)[0:] if o >= 8 else "")
        print(f"\n== references as u16 ==")
        for o in range(0, len(blob) - 2, 2):
            if struct.unpack_from("<H", blob, o)[0] == (a & 0xFFFF) and a < 0x10000:
                print(f"  blob+0x{o:05X}")


if __name__ == "__main__":
    main()
