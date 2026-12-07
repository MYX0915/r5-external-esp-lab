"""w2s_test.py -- world-to-screen using the game's camera matrix.

The matrix at RVA 0x6376390 is a camera-to-world transform stored column-major:
its columns are the camera basis vectors and its fourth column is the camera
position. Checked on a live frame:

    col0 = ( 0.0007, -1.0000,  0.0000)   right   ~ -Y
    col1 = (-0.0005,  0.0000,  1.0000)   up      ~ +Z   (Apex is Z-up)
    col2 = (-1.0000, -0.0007, -0.0005)   forward ~ -X
    col3 = (-11815,   459,    1639)      camera position

right x up = forward, so the basis is orthonormal and usable.

World to screen then is:

    rel   = world - cam
    vx    = rel . right
    vy    = rel . up
    vz    = rel . forward          (depth along the view direction)
    if vz <= 0: behind
    sx    = W/2 + (vx / vz) * (W/2) / tan(fovX/2)
    sy    = H/2 - (vy / vz) * (W/2) / tan(fovX/2)

The vertical scale uses W/2 as well because fovY follows from the aspect
ratio; using H/2 would double-apply it.
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities
import ctypes

k32 = ctypes.WinDLL("kernel32")
RVA_CAM = 0x6376390
W, H = 1920, 1080


def get_cam(base):
    b = read_batch([(base + RVA_CAM, 64)])[0]
    return struct.unpack("<16f", b) if b else None


def basis(m):
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    pos = (m[3], m[7], m[11])
    return right, up, fwd, pos


def w2s(right, up, fwd, pos, p, fov_x, flip=False):
    rx, ry, rz = p[0] - pos[0], p[1] - pos[1], p[2] - pos[2]
    vx = rx * right[0] + ry * right[1] + rz * right[2]
    vy = rx * up[0] + ry * up[1] + rz * up[2]
    vz = rx * fwd[0] + ry * fwd[1] + rz * fwd[2]
    if flip:
        vz = -vz
        vx = -vx
    if vz <= 0.01:
        return None
    t = math.tan(math.radians(fov_x) / 2)
    sx = W / 2 + (vx / vz) * (W / 2) / t
    sy = H / 2 - (vy / vz) * (W / 2) / t
    return sx, sy


def main():
    base = int(sys.argv[1], 16)
    m = get_cam(base)
    if not m:
        print("cannot read camera matrix")
        return
    right, up, fwd, pos = basis(m)
    print(f"cam pos ({pos[0]:.1f},{pos[1]:.1f},{pos[2]:.1f})")
    print(f"right  ({right[0]:+.3f},{right[1]:+.3f},{right[2]:+.3f})")
    print(f"up     ({up[0]:+.3f},{up[1]:+.3f},{up[2]:+.3f})")
    print(f"fwd    ({fwd[0]:+.3f},{fwd[1]:+.3f},{fwd[2]:+.3f})")

    h, shm = open_shm()
    if not shm:
        print("shm unavailable")
        return
    try:
        cams, ang, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    for flip in (False, True):
        print(f"\n===== flip={flip} =====")
        for fov in (70, 80, 90, 100, 110):
            row = []
            for e in ents:
                r = w2s(right, up, fwd, pos, e["pos"], fov, flip)
                if r and 0 <= r[0] <= W and 0 <= r[1] <= H:
                    row.append(f"{e['name'][:12]}@({r[0]:.0f},{r[1]:.0f})")
            print(f"  fov {fov:5.1f}: onscreen {len(row)}  "
                  + ("  ".join(row[:4]) if row else ""))


if __name__ == "__main__":
    main()
