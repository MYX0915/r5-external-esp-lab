"""read_bone_parents.py -- pull the bone hierarchy straight out of studiohdr.

We already reach the header through entity+0xFD0 -> mid -> +0x08, so there is
no need to trace m_pStudioHdr with scanptr. The Source layout puts:

    studiohdr_t + 0x9C  numbones
    studiohdr_t + 0xA0  boneindex   (relative to the header base)
    mstudiobone_t + 0x00 sznameindex
    mstudiobone_t + 0x04 parent     (-1 for the root)

The entry stride differs between Source branches, so several candidates are
probed and the one whose parent indices all validate wins.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

STRIDES = [0xB4, 0x5C, 0x60, 0x64, 0x90, 0x94, 0x98, 0xA8]


def main():
    ent = int(sys.argv[1], 16)
    b = read_batch([(ent + 0xFD0, 8)])[0]
    if not b:
        print("entity+0xFD0 unreadable")
        return
    mid = struct.unpack("<Q", b)[0]
    m = read_batch([(mid, 0x20)])[0]
    hdr = struct.unpack_from("<Q", m, 8)[0]
    print(f"entity 0x{ent:X}  mid 0x{mid:X}  studiohdr 0x{hdr:X}")

    hb = read_batch([(hdr, 0xC0)])[0]
    if not hb:
        print("header unreadable")
        return
    name = hb[0x0C:0x4C].split(b"\0")[0].decode("latin1", "replace")
    print(f"  model name: {name!r}")

    for off in (0x9C, 0xA0, 0xA4, 0xA8):
        v = struct.unpack_from("<i", hb, off)[0]
        print(f"  hdr+0x{off:02X} = {v} (0x{v & 0xFFFFFFFF:X})")

    numbones = struct.unpack_from("<i", hb, 0x9C)[0]
    boneindex = struct.unpack_from("<i", hb, 0xA0)[0]
    print(f"\n  numbones = {numbones}   boneindex = 0x{boneindex:X}")

    if not (1 <= numbones <= 512):
        print("  numbones out of range; header layout differs, probing blind")
        # look for a plausible numbones: a small int followed by a plausible offset
        for p in range(0x80, 0x120, 4):
            nb = struct.unpack_from("<i", hb, p)[0]
            bi = struct.unpack_from("<i", hb, p + 4)[0]
            if 50 <= nb <= 300 and 0x200 <= bi < 0x200000:
                print(f"    candidate at hdr+0x{p:X}: numbones={nb} boneindex=0x{bi:X}")
        return

    print(f"\n  testing strides at hdr+0x{boneindex:X}:")
    for stride in STRIDES:
        blob = read_batch([(hdr + boneindex, min(stride * numbones, 0x4000))])[0]
        if not blob:
            print(f"    stride 0x{stride:02X}: unreadable")
            continue
        n = len(blob) // stride
        n = min(n, numbones)
        valid = 0
        roots = 0
        parents = []
        for k in range(n):
            p = struct.unpack_from("<i", blob, k * stride + 4)[0]
            parents.append(p)
            if p == -1:
                roots += 1
                valid += 1
            elif 0 <= p < numbones and p != k:
                valid += 1
        ok = n > 0 and valid / n > 0.9
        print(f"    stride 0x{stride:02X}: n={n:3d} valid={valid}/{n} "
              f"roots={roots}  {'<== MATCH' if ok else ''}")
        if ok:
            print(f"      first 20 parents: {parents[:20]}")
            return


if __name__ == "__main__":
    main()
