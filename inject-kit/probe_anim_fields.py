"""probe_anim_fields.py -- look for the bone array pointer inside the animation
field cluster of DT_BaseAnimating.

The local offset table names the animation fields:

    0xD44 m_itemFlavorGUID   0xD50 m_nSkin      0xD54 m_skinMod
    0xD5C m_nBody            0xD60 m_camoIndex  0xDA0 m_nForceBone
    0xE04 m_bSequenceFinished 0xE08 m_lockedAnimDeltaYaw 0xE10 m_flModelScale
    0x978 m_animRelativeData

m_nForceBone + 0x48 = 0xDE8 falls inside the unnamed gap between 0xDA0 and
0xE04, so this dumps both clusters and tests every qword as a pointer to a
matrix3x4 array.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


def dot(a, b):
    return a[0]*b[0] + a[1]*b[1] + a[2]*b[2]


def matrun(blob, stride=0x30):
    n = 0
    for k in range(len(blob) // stride):
        f = struct.unpack_from("<12f", blob, k * stride)
        r0, r1, r2 = f[0:3], f[4:7], f[8:11]
        if all(0.9 < dot(r, r) < 1.1 for r in (r0, r1, r2)) \
           and abs(dot(r0, r1)) < 0.15 and abs(dot(r0, r2)) < 0.15 \
           and abs(dot(r1, r2)) < 0.15:
            n += 1
        else:
            break
    return n


def probe(ent, off, size, label):
    b = read_batch([(ent + off, size)])[0]
    if not b:
        print(f"  {label}: 读失败")
        return
    print(f"\n=== {label}  entity+0x{off:X} (0x{size:X} 字节) ===")
    for p in range(0, len(b) - 8, 8):
        v = struct.unpack_from("<Q", b, p)[0]
        note = ""
        if 0x10000 < v < 0x7FFFFFFFFFFF:
            t = read_batch([(v, 0x30 * 6)])[0]
            if t:
                n = matrun(t)
                if n >= 2:
                    note = f"  <== MATRIX RUN {n}"
        f = struct.unpack_from("<2f", b, p)
        print(f"  +0x{off + p:05X}  0x{v:016X}  f=({f[0]:12.3f},{f[1]:12.3f}){note}")


def main():
    ent = int(sys.argv[1], 16)
    print(f"entity 0x{ent:X}")
    probe(ent, 0x960, 0xA0, "m_animRelativeData 周边")
    probe(ent, 0xD40, 0xE0, "m_nForceBone 周边")


if __name__ == "__main__":
    main()
