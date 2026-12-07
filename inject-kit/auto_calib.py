"""auto_calib.py -- wait for the game to be in the foreground, then capture and
project the entity list with the game's own camera matrix.

The game loses the foreground whenever a chat message is read, so this polls
until the captured frame actually looks like the game (dark, centre region)
instead of the editor window, then does the measurement.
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


def project(m, p, fov_x):
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    pos = (m[3], m[7], m[11])
    rx, ry, rz = p[0]-pos[0], p[1]-pos[1], p[2]-pos[2]
    vx = rx*right[0] + ry*right[1] + rz*right[2]
    vy = rx*up[0] + ry*up[1] + rz*up[2]
    vz = -(rx*fwd[0] + ry*fwd[1] + rz*fwd[2])
    if vz <= 0.05:
        return None, vz
    t = math.tan(math.radians(fov_x) / 2)
    return (W/2 + (vx/vz) * (W/2) / t,
            H/2 - (vy/vz) * (W/2) / t), vz


def main():
    base = int(sys.argv[1], 16)
    fov = float(sys.argv[2]) if len(sys.argv) > 2 else 80.0
    wait = int(sys.argv[3]) if len(sys.argv) > 3 else 40

    import ctypes.wintypes as wt
    u32 = ctypes.WinDLL("user32")

    def foreground_is_apex():
        h = u32.GetForegroundWindow()
        if not h:
            return False, ""
        n = u32.GetWindowTextLengthW(h)
        if n <= 0:
            return False, ""
        b = ctypes.create_unicode_buffer(n + 1)
        u32.GetWindowTextW(h, b, n + 1)
        return ("Apex Legends" in b.value), b.value

    import dxcam
    cam = dxcam.create(region=(0, 0, W, H), output_color="BGR")
    cam.start(target_fps=60, video_mode=True)
    time.sleep(0.5)

    img = None
    t0 = time.time()
    while time.time() - t0 < wait:
        f = cam.get_latest_frame()
        if f is None:
            time.sleep(0.02)
            continue
        ok, title = foreground_is_apex()
        if ok:
            img = f
            print(f"foreground window: {title!r}")
            break
        time.sleep(0.05)

    if img is None:
        print(f"Apex never became the foreground window within {wait}s")
        cam.stop(); cam.release()
        return
    print(f"captured frame, centre mean {img[200:880,480:1440].mean():.1f}")

    b = read_batch([(base + RVA_CAM, 64)])[0]
    m = struct.unpack("<16f", b)
    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    vis = img.copy()
    print(f"fov={fov}")
    n = 0
    for e in ents:
        r, vz = project(m, e["pos"], fov)
        if not r:
            continue
        x, y = int(r[0]), int(r[1])
        if not (-300 < x < W+300 and -300 < y < H+300):
            continue
        cv2.drawMarker(vis, (x, y), (0, 255, 255), cv2.MARKER_CROSS, 26, 2)
        cv2.putText(vis, f"{e['name'][:12]} d={vz:.0f}", (x+8, y-6),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.55, (0, 255, 255), 1)
        print(f"  {e['name'][:18]:20s} d={vz:7.0f} -> ({x:5d},{y:5d})")
        n += 1

    cv2.imwrite(r"obj\auto_calib.png", vis)
    cam.stop(); cam.release()
    print(f"\n  {n} entities projected, wrote obj\\auto_calib.png")


if __name__ == "__main__":
    main()
