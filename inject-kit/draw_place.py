"""draw_place.py -- draw the bone array under several placement hypotheses so
the right one can be picked visually.

The skeleton spans z = -106.3 .. 0 in model space with the root at the origin,
so anchoring the lowest joint on the entity origin puts a 106-unit figure
standing on the ground. Other axis choices are drawn in different colours for
comparison.
"""

import ctypes
import ctypes.wintypes as wt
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
u32 = ctypes.WinDLL("user32", use_last_error=True)
RVA_CAM = 0x6376390
W, H = 1920, 1080
SKEL = 0x2733CFC0
NBONE = 101


def focus_game():
    found = [0]
    EP = ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)

    def cb(h, _):
        if not u32.IsWindowVisible(h):
            return True
        n = u32.GetWindowTextLengthW(h)
        if n <= 0:
            return True
        b = ctypes.create_unicode_buffer(n + 1)
        u32.GetWindowTextW(h, b, n + 1)
        if "Apex Legends" in b.value:
            found[0] = h
            return False
        return True

    u32.EnumWindows(EP(cb), 0)
    h = found[0]
    if not h:
        return False
    u32.ShowWindow(h, 9)
    time.sleep(0.3)
    if u32.GetForegroundWindow() != h:
        u32.keybd_event(0x12, 0, 0, 0)
        u32.keybd_event(0x12, 0, 2, 0)
        time.sleep(0.05)
        u32.SetForegroundWindow(h)
        time.sleep(0.5)
    return u32.GetForegroundWindow() == h


def main():
    base = int(sys.argv[1], 16)

    if not focus_game():
        print("cannot focus apex")
        return
    time.sleep(0.6)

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
    if img is None:
        print("capture failed")
        return

    m = struct.unpack("<16f", read_batch([(base + RVA_CAM, 64)])[0])
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    cpos = (m[3], m[7], m[11])

    blob = read_batch([(SKEL, 0x30 * NBONE)])[0]
    if not blob:
        print("bone array unreadable")
        return
    bones = [struct.unpack_from("<12f", blob, k * 0x30)[3:12:4]
             for k in range(NBONE)]
    minz = min(b[2] for b in bones)

    def proj(p):
        rx, ry, rz = p[0]-cpos[0], p[1]-cpos[1], p[2]-cpos[2]
        vx = rx*right[0] + ry*right[1] + rz*right[2]
        vy = rx*up[0] + ry*up[1] + rz*up[2]
        vz = -(rx*fwd[0] + ry*fwd[1] + rz*fwd[2])
        if vz <= 0.1:
            return None
        s = (W/2.0) / math.tan(math.radians(106.1)/2)
        return (int(W/2 + (vx/vz)*s), int(H/2 - (vy/vz)*s))

    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    ents = [e for e in ents if e["name"]]
    near = sorted(ents, key=lambda e: sum((e["pos"][i]-cpos[i])**2
                                          for i in range(3)))[:3]
    vis = img.copy()
    cols = [(0, 255, 255), (0, 255, 0), (255, 128, 0)]
    tags = ["A feet-anchored", "B as-is", "C swap yz"]
    for ei, e in enumerate(near):
        ex, ey, ez = e["pos"]
        col = cols[ei % len(cols)]
        variants = [
            [(ex+b[0], ey+b[1], ez+(b[2]-minz)) for b in bones],   # A
            [(ex+b[0], ey+b[1], ez+b[2]) for b in bones],          # B
            [(ex+b[0], ey+b[2], ez+b[1]) for b in bones],          # C
        ]
        for vi, pts in enumerate(variants):
            c2 = cols[vi % len(cols)]
            for p in pts:
                q = proj(p)
                if q and 0 <= q[0] < W and 0 <= q[1] < H:
                    cv2.circle(vis, q, 2, c2, -1)
        # label
        q = proj((ex, ey, ez + 78))
        if q and 0 <= q[0] < W and 0 <= q[1] < H:
            cv2.putText(vis, f"{e['name'][:10]}#{ei}", (q[0]-30, q[1]-10),
                        cv2.FONT_HERSHEY_SIMPLEX, 0.5, col, 1)
        print(f"  entity#{ei} {e['name'][:14]:16s} ({ex:.0f},{ey:.0f},{ez:.0f})")

    print("  yellow=A feet-anchored  green=B as-is  orange=C swap yz")
    cv2.imwrite(r"obj\draw_place.png", vis)
    print("  wrote obj\\draw_place.png")


if __name__ == "__main__":
    main()
