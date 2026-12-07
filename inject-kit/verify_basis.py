"""verify_basis.py -- can the camera basis be rebuilt from the driver's angles?

The overlay cannot read the game module, so it cannot use the camera matrix
directly. But the driver already publishes the camera position and the view
angles. If the basis vectors can be reconstructed from those two, the overlay
needs no driver change at all.

This compares the matrix basis (ground truth) against a basis built from
(pitch, yaw) for the standard Source conventions.
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
import ctypes
import ctypes.wintypes as wt

k32 = ctypes.WinDLL("kernel32")
k32.OpenFileMappingW.restype = wt.HANDLE
k32.OpenFileMappingW.argtypes = [wt.DWORD, wt.BOOL, wt.LPCWSTR]
k32.MapViewOfFile.restype = ctypes.c_void_p
k32.MapViewOfFile.argtypes = [wt.HANDLE, wt.DWORD, wt.DWORD, wt.DWORD,
                              ctypes.c_size_t]
k32.UnmapViewOfFile.argtypes = [ctypes.c_void_p]
k32.CloseHandle.argtypes = [wt.HANDLE]

RVA_CAM = 0x6376390


def read_shm_header():
    h = k32.OpenFileMappingW(0x0004, False, "Global\\mdump_shm_current")
    if not h:
        return None
    p = k32.MapViewOfFile(h, 0x0004, 0, 0, 8)
    if not p:
        k32.CloseHandle(h)
        return None
    magic, gen = struct.unpack("<II", ctypes.string_at(p, 8))
    k32.UnmapViewOfFile(ctypes.c_void_p(p))
    if magic != 0x4853444D:
        k32.CloseHandle(h)
        return None
    h2 = k32.OpenFileMappingW(0x0004, False, f"Global\\mdump_shm_v{gen}")
    if not h2:
        k32.CloseHandle(h)
        return None
    p2 = k32.MapViewOfFile(h2, 0x0004, 0, 0, 0x60)
    if not p2:
        k32.CloseHandle(h2)
        k32.CloseHandle(h)
        return None
    buf = ctypes.string_at(p2, 0x60)
    k32.UnmapViewOfFile(ctypes.c_void_p(p2))
    k32.CloseHandle(h2)
    k32.CloseHandle(h)
    cam = struct.unpack_from("<fff", buf, 0x10)
    ang = struct.unpack_from("<fff", buf, 0x1C)
    return cam, ang


def main():
    base = int(sys.argv[1], 16)
    out = read_shm_header()
    if not out:
        print("shm unavailable")
        return
    cam, ang = out
    print(f"shm cam ({cam[0]:.2f},{cam[1]:.2f},{cam[2]:.2f})")
    print(f"shm ang ({ang[0]:.3f},{ang[1]:.3f},{ang[2]:.3f})  (pitch,yaw,roll)")

    b = read_batch([(base + RVA_CAM, 64)])[0]
    m = struct.unpack("<16f", b)
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    pos = (m[3], m[7], m[11])
    print(f"\nmatrix:")
    print(f"  right   ({right[0]:+.4f},{right[1]:+.4f},{right[2]:+.4f})")
    print(f"  up      ({up[0]:+.4f},{up[1]:+.4f},{up[2]:+.4f})")
    print(f"  forward ({fwd[0]:+.4f},{fwd[1]:+.4f},{fwd[2]:+.4f})")
    print(f"  pos     ({pos[0]:.2f},{pos[1]:.2f},{pos[2]:.2f})")
    print(f"  pos matches shm cam: "
          f"{abs(pos[0]-cam[0])<0.5 and abs(pos[1]-cam[1])<0.5 and abs(pos[2]-cam[2])<0.5}")

    p = math.radians(ang[0])
    y = math.radians(ang[1])

    # candidate conventions, forward = +X family (since matrix forward ~ -X,
    # the actual view direction is +X, which is what we negate in W2S)
    cands = {
        "fwd=+X pitch->-Z": (math.cos(p)*math.cos(y), math.cos(p)*math.sin(y), -math.sin(p)),
        "fwd=+X pitch->+Z": (math.cos(p)*math.cos(y), math.cos(p)*math.sin(y),  math.sin(p)),
        "fwd=+Y pitch->+Z": (-math.cos(p)*math.sin(y), math.cos(p)*math.cos(y), math.sin(p)),
    }
    # the matrix stores forward as its col2 and W2S negates it, so compare
    # against -fwd
    target = (-fwd[0], -fwd[1], -fwd[2])
    print(f"\nview direction (= -matrix forward) = "
          f"({target[0]:+.4f},{target[1]:+.4f},{target[2]:+.4f})")
    for name, v in cands.items():
        d = sum(v[i]*target[i] for i in range(3))
        err = math.degrees(math.acos(max(-1, min(1, d))))
        print(f"  {name:20s} -> ({v[0]:+.4f},{v[1]:+.4f},{v[2]:+.4f})  "
              f"angle error {err:6.2f} deg")


if __name__ == "__main__":
    main()
