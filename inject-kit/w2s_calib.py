"""w2s_calib.py -- capture a frame and the matching camera/entity state.

Both are taken in the same script so the comparison is as close to
simultaneous as possible: grab the frame first (fast), then read the view
matrix and the entity list, and finally write a marked-up image showing where
W2S puts the feet of each entity.
"""

import ctypes
import math
import struct
import sys
import time

import cv2
import numpy as np

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

k32 = ctypes.WinDLL("kernel32")
RVA_CAM = 0x6376390
W, H = 1920, 1080


def grab():
    import dxcam
    cam = dxcam.create(region=(0, 0, W, H), output_color="BGR")
    cam.start(target_fps=30, video_mode=True)
    time.sleep(0.4)
    img = None
    for _ in range(40):
        img = cam.get_latest_frame()
        if img is not None:
            break
        time.sleep(0.02)
    cam.stop()
    cam.release()
    return img


def w2s(right, up, fwd, pos, p, fov_x):
    rx, ry, rz = p[0] - pos[0], p[1] - pos[1], p[2] - pos[2]
    vx = rx * right[0] + ry * right[1] + rz * right[2]
    vy = rx * up[0] + ry * up[1] + rz * up[2]
    vz = -(rx * fwd[0] + ry * fwd[1] + rz * fwd[2])
    if vz <= 0.01:
        return None
    t = math.tan(math.radians(fov_x) / 2)
    return (W / 2 + (vx / vz) * (W / 2) / t,
            H / 2 - (vy / vz) * (W / 2) / t)


def main():
    base = int(sys.argv[1], 16)
    fov = float(sys.argv[2]) if len(sys.argv) > 2 else 90.0

    img = grab()
    if img is None:
        print("capture failed")
        return
    cv2.imwrite(r"obj\calib_raw.png", img)

    b = read_batch([(base + RVA_CAM, 64)])[0]
    if not b:
        print("no camera matrix")
        return
    m = struct.unpack("<16f", b)
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    pos = (m[3], m[7], m[11])

    h, shm = open_shm()
    if not shm:
        print("no shm")
        return
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    vis = img.copy()
    print(f"cam ({pos[0]:.0f},{pos[1]:.0f},{pos[2]:.0f})  fov={fov}")
    for e in ents:
        r = w2s(right, up, fwd, pos, e["pos"], fov)
        if not r:
            continue
        x, y = int(r[0]), int(r[1])
        if not (-200 < x < W + 200 and -200 < y < H + 200):
            continue
        col = (0, 255, 255)
        cv2.drawMarker(vis, (x, y), col, cv2.MARKER_CROSS, 24, 2)
        cv2.putText(vis, e["name"][:14], (x + 8, y - 6),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.5, col, 1)
        print(f"  {e['name'][:20]:22s} world=({e['pos'][0]:8.0f},"
              f"{e['pos'][1]:8.0f},{e['pos'][2]:7.0f})  -> ({x},{y})")

    cv2.imwrite(r"obj\calib_w2s.png", vis)
    print("\n  wrote obj\\calib_raw.png and obj\\calib_w2s.png")


if __name__ == "__main__":
    main()
