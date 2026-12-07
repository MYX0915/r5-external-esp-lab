"""check_matrix.py -- inspect the camera matrices found by vmfind.

The earlier conclusion was "these are view matrices, no extra precision".
That only checked the rotation part. A view-projection matrix would carry
m[0][0] = 1/tan(fovX/2) and m[1][1] = 1/tan(fovY/2), which is exactly what
we could never calibrate by hand.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

RVAS = [0x6376390, 0x6385840, 0x63A59A0, 0x63B5A50]


def fmt(m):
    return ("  [{:9.4f} {:9.4f} {:9.4f} {:12.3f}]\n"
            "  [{:9.4f} {:9.4f} {:9.4f} {:12.3f}]\n"
            "  [{:9.4f} {:9.4f} {:9.4f} {:12.3f}]\n"
            "  [{:9.4f} {:9.4f} {:9.4f} {:12.3f}]").format(*m)


def main():
    base = int(sys.argv[1], 16)
    print(f"module base 0x{base:X}")

    for rva in RVAS:
        addr = base + rva
        b = read_batch([(addr, 64)])[0]
        if not b:
            print(f"\n  0x{rva:X}: unreadable")
            continue
        m = struct.unpack("<16f", b)
        print(f"\n  === RVA 0x{rva:X}  (0x{addr:X}) ===")
        print(fmt(m))

        # projection signature: m[3] should be [0,0,-1,0] (or similar) and
        # m[0][0], m[1][1] positive and > 1
        print(f"    m[0][0]={m[0]:.4f}  m[1][1]={m[5]:.4f}  "
              f"m[2][2]={m[10]:.4f}  m[3][3]={m[15]:.4f}")
        if m[5] > 0.5:
            fovy = 2 * __import__("math").degrees(
                __import__("math").atan(1.0 / m[5]))
            print(f"    -> looks like a PROJECTION: fovY = {fovy:.2f} deg")
        else:
            print(f"    -> rotation/translation only (not a projection)")


if __name__ == "__main__":
    main()
