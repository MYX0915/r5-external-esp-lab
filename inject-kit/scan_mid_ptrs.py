"""scan_mid_ptrs.py -- find the bone matrix array through the studiohdr chain.

The reference says the bone array hangs off the CPlayer studiohdr pointer with
two levels of indirection: CPlayer -> m_pStudioHdr -> bone_matrix_array.

We already have entity+0xFD0 -> mid, and mid+0x08 -> studiohdr. Earlier only
mid+0x10 and mid+0x18 were tried, so this walks every qword in mid and asks
whether its target looks like a matrix3x4 array (unit-length rows, many of
them in a row).
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


def dot(a, b):
    return a[0]*b[0] + a[1]*b[1] + a[2]*b[2]


def matrun(blob, stride=0x30):
    """count leading consecutive entries whose 3x3 part is near orthonormal"""
    n = len(blob) // stride
    ok = 0
    for k in range(n):
        f = struct.unpack_from("<12f", blob, k * stride)
        r0, r1, r2 = f[0:3], f[4:7], f[8:11]
        if all(0.9 < dot(r, r) < 1.1 for r in (r0, r1, r2)) \
           and abs(dot(r0, r1)) < 0.15 and abs(dot(r0, r2)) < 0.15 \
           and abs(dot(r1, r2)) < 0.15:
            ok += 1
        else:
            break
    return ok


def main():
    ent = int(sys.argv[1], 16)
    b = read_batch([(ent + 0xFD0, 8)])[0]
    if not b:
        print("entity+0xFD0 unreadable")
        return
    mid = struct.unpack("<Q", b)[0]
    print(f"entity 0x{ent:X}  mid 0x{mid:X}")

    mb = read_batch([(mid, 0x400)])[0]
    if not mb:
        print("mid unreadable")
        return
    hdr = struct.unpack_from("<Q", mb, 8)[0]
    print(f"mid+0x08 = studiohdr 0x{hdr:X}")

    print("\nqwords in mid whose target starts a matrix run:")
    found = 0
    for p in range(0, len(mb) - 8, 8):
        v = struct.unpack_from("<Q", mb, p)[0]
        if v < 0x10000 or v > 0x7FFFFFFFFFFF:
            continue
        t = read_batch([(v, 0x30 * 8)])[0]
        if not t:
            continue
        n = matrun(t)
        if n >= 3:
            print(f"  mid+0x{p:03X} -> 0x{v:X}   matrix_run={n}")
            found += 1
    if not found:
        print("  none in mid")

    print("\nalso scan the studiohdr itself for pointers to matrix runs:")
    found = 0
    for off in (0, 0x1000, 0x10000, 0x20000, 0x40000):
        hb = read_batch([(hdr + off, 0x4000)])[0]
        if not hb:
            continue
        for p in range(0, len(hb) - 8, 8):
            v = struct.unpack_from("<Q", hb, p)[0]
            if v < 0x10000 or v > 0x7FFFFFFFFFFF:
                continue
            t = read_batch([(v, 0x30 * 8)])[0]
            if not t:
                continue
            n = matrun(t)
            if n >= 3:
                print(f"  hdr+0x{off + p:05X} -> 0x{v:X}   matrix_run={n}")
                found += 1
                if found > 20:
                    return
    if not found:
        print("  none in header regions probed")

    print(f"\nentity back-reference search (qword == 0x{ent:X}):")
    hits = 0
    for name, base, size in (("mid", mid, 0x400), ("hdr", hdr, 0x4000)):
        blob = read_batch([(base, size)])[0]
        if not blob:
            continue
        for p in range(0, len(blob) - 8, 8):
            v = struct.unpack_from("<Q", blob, p)[0]
            if v == ent:
                print(f"  {name}+0x{p:X} == entity")
                hits += 1
    if not hits:
        print("  none")


if __name__ == "__main__":
    main()
