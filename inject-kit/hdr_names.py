"""hdr_names.py -- dump the printable string pool inside studiohdr.

The bone records could not be located by the classic numbones/boneindex pair,
but the name table itself is plainly visible. Dumping it in order shows whether
the pool lists one name per bone (which would let the array index be mapped to
a bone name directly).
"""

import re
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


def main():
    ent = int(sys.argv[1], 16)
    b = read_batch([(ent + 0xFD0, 8)])[0]
    mid = struct.unpack("<Q", b)[0]
    hdr = struct.unpack_from("<Q", read_batch([(mid, 0x20)])[0], 8)[0]
    blob = read_batch([(hdr, 0x4000)])[0]
    print(f"studiohdr 0x{hdr:X}  model {blob[0x0C:0x30].split(b'\0')[0]!r}")

    for m in re.finditer(rb"[a-zA-Z_][a-zA-Z0-9_./-]{2,}", blob):
        if m.start() < 0x500:
            continue
        s = m.group().decode("ascii")
        if "dummy" in s or "texart" in s or "maya" in s:
            continue
        print(f"  +0x{m.start():04X}  {s}")


if __name__ == "__main__":
    main()
