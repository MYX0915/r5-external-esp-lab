"""solve_fov.py -- solve the projection scale from a ground-truth screen point.

Rather than guessing FOV, take one known world point whose screen position is
observable, compute its normalised camera coordinates (vx/vz, vy/vz), and
solve for the pixel scale that maps camera space to screen space:

    sx = W/2 + (vx/vz) * scale_x   ->  scale_x = (sx - W/2) / (vx/vz)
    sy = H/2 - (vy/vz) * scale_y   ->  scale_y = (H/2 - sy) / (vy/vz)

If scale_x and scale_y come out equal, the projection is a plain pinhole and
    fovX = 2 * atan((W/2) / scale)
If they differ, the vertical FOV is independent and something else is wrong.
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

RVA_CAM = 0x6376390
W, H = 1920, 1080


def main():
    base = int(sys.argv[1], 16)
    wx, wy, wz = (float(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4]))
    sx, sy = float(sys.argv[5]), float(sys.argv[6])

    b = read_batch([(base + RVA_CAM, 64)])[0]
    m = struct.unpack("<16f", b)
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    pos = (m[3], m[7], m[11])

    rx, ry, rz = wx - pos[0], wy - pos[1], wz - pos[2]
    vx = rx*right[0] + ry*right[1] + rz*right[2]
    vy = rx*up[0] + ry*up[1] + rz*up[2]
    vz = -(rx*fwd[0] + ry*fwd[1] + rz*fwd[2])

    print(f"camera ({pos[0]:.1f},{pos[1]:.1f},{pos[2]:.1f})")
    print(f"world  ({wx:.1f},{wy:.1f},{wz:.1f})")
    print(f"rel    ({rx:.1f},{ry:.1f},{rz:.1f})  vz={vz:.2f}")
    if abs(vz) < 0.01:
        print("degenerate")
        return

    nx = vx / vz
    ny = vy / vz
    print(f"normalised camera coords: nx={nx:+.5f}  ny={ny:+.5f}")

    scale_x = (sx - W/2) / nx if abs(nx) > 1e-6 else float("nan")
    scale_y = (H/2 - sy) / ny if abs(ny) > 1e-6 else float("nan")
    print(f"\nground truth screen ({sx:.0f},{sy:.0f})")
    print(f"  implied scale_x = {scale_x:9.2f}  -> fovX = "
          f"{2*math.degrees(math.atan((W/2)/scale_x)) if scale_x == scale_x and scale_x > 0 else float('nan'):.2f} deg")
    print(f"  implied scale_y = {scale_y:9.2f}  -> fovY = "
          f"{2*math.degrees(math.atan((H/2)/scale_y)) if scale_y == scale_y and scale_y > 0 else float('nan'):.2f} deg")
    if scale_x == scale_x and scale_y == scale_y and scale_x > 0 and scale_y > 0:
        print(f"  ratio scale_y/scale_x = {scale_y/scale_x:.4f} "
              f"(should be 1.0000 for a plain pinhole)")
        print(f"  ratio fovY/fovX = "
              f"{(2*math.degrees(math.atan((H/2)/scale_y))) / (2*math.degrees(math.atan((W/2)/scale_x))):.4f}")


if __name__ == "__main__":
    main()
