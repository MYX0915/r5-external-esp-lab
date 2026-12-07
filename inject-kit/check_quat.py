"""check_quat.py -- verify m_animEntityToRefRotation at entity+0x978+0x50.

If the quaternion is the entity's world orientation, converting it to yaw must
match the view angles the driver already publishes for the local player. That
comparison is the cheapest possible test: the local player's yaw is known
exactly, so a match confirms the field, and a mismatch rules it out.

Both component orders are tried because Source is inconsistent about whether
w comes first.
"""

import ctypes
import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

k32 = ctypes.WinDLL("kernel32")


def yaw_from_quat(q, w_first=True):
    if w_first:
        w, x, y, z = q
    else:
        x, y, z, w = q
    n = math.sqrt(w*w + x*x + y*y + z*z)
    if n < 1e-6:
        return None
    w, x, y, z = w/n, x/n, y/n, z/n
    # rotation about Z (Apex is Z-up) -> yaw
    yaw = math.atan2(2.0 * (w*z + x*y), 1.0 - 2.0 * (y*y + z*z))
    return math.degrees(yaw)


def qmul(a, b):
    aw, ax, ay, az = a
    bw, bx, by, bz = b
    return (aw*bw - ax*bx - ay*by - az*bz,
            aw*bx + ax*bw + ay*bz - az*by,
            aw*by - ax*bz + ay*bw + az*bx,
            aw*bz + ax*by - ay*bx + az*bw)


def mat_to_quat(f):
    """3x3 in f[0:3], f[4:7], f[8:11] (rows). return (w,x,y,z)."""
    m00, m01, m02 = f[0], f[1], f[2]
    m10, m11, m12 = f[4], f[5], f[6]
    m20, m21, m22 = f[8], f[9], f[10]
    tr = m00 + m11 + m22
    if tr > 0:
        s = math.sqrt(tr + 1.0) * 2
        w = 0.25 * s
        x = (m21 - m12) / s
        y = (m02 - m20) / s
        z = (m10 - m01) / s
    elif m00 > m11 and m00 > m22:
        s = math.sqrt(1.0 + m00 - m11 - m22) * 2
        w = (m21 - m12) / s
        x = 0.25 * s
        y = (m01 + m10) / s
        z = (m02 + m20) / s
    elif m11 > m22:
        s = math.sqrt(1.0 + m11 - m00 - m22) * 2
        w = (m02 - m20) / s
        x = (m01 + m10) / s
        y = 0.25 * s
        z = (m12 + m21) / s
    else:
        s = math.sqrt(1.0 + m22 - m00 - m11) * 2
        w = (m10 - m01) / s
        x = (m02 + m20) / s
        y = (m12 + m21) / s
        z = 0.25 * s
    return (w, x, y, z)


def main():
    ent = int(sys.argv[1], 16)
    h, shm = open_shm()
    try:
        cams, ang, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    print(f"driver view angles: pitch={ang[0]:.2f}  yaw={ang[1]:.2f}")

    print(f"\nentity {ent if ent else 'n/a'} (local player)")
    if ent:
        blob = read_batch([(ent + 0x978, 0x80)])[0]
        if blob:
            print("  entity+0x978 raw (8 qwords):")
            for p in range(0, 0x80, 8):
                v = struct.unpack_from("<Q", blob, p)[0]
                f2 = struct.unpack_from("<2f", blob, p)
                print(f"    +0x{p:03X}  0x{v:016X}   f=({f2[0]:10.3f},{f2[1]:10.3f})")

            for off, label in ((0x50, "m_animEntityToRefRotation"),
                               (0x18, "m_animInitialRot"),
                               (0x34, "m_animInitialCorrectRot")):
                q = struct.unpack_from("<4f", blob, off)
                n = math.sqrt(sum(x*x for x in q))
                yw = yaw_from_quat(q, True)
                yn = yaw_from_quat(q, False)
                print(f"\n  {label} @ +0x{off:02X}")
                print(f"    quat = {tuple(round(x, 4) for x in q)}  |q|={n:.4f}")
                if yw is not None:
                    print(f"    yaw (w,x,y,z) = {yw:8.2f}   "
                          f"diff_from_driver = {yw - ang[1]:8.2f}")
                if yn is not None:
                    print(f"    yaw (x,y,z,w) = {yn:8.2f}   "
                          f"diff_from_driver = {yn - ang[1]:8.2f}")

    print("\n  --- dummies for comparison ---")
    for e in ents:
        if not e["name"].startswith("npc_"):
            continue
        a = e.get("addr") or e.get("inst")
        if not a:
            continue
        blob = read_batch([(a + 0x978 + 0x50, 4 * 4)])[0]
        if not blob:
            continue
        q = struct.unpack("<4f", blob)
        n = math.sqrt(sum(x*x for x in q))
        yw = yaw_from_quat(q, True)
        yn = yaw_from_quat(q, False)
        ys = f"{yw:8.2f}" if yw is not None else "    None"
        ns = f"{yn:8.2f}" if yn is not None else "    None"
        print(f"    {e['name']:14s} quat={tuple(round(x,3) for x in q)} "
              f"|q|={n:.3f}  yaw_wfirst={ys}  yaw_xyzW={ns}")


if __name__ == "__main__":
    main()
