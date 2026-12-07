"""test_bones_live.py -- project a candidate bone array onto every entity.

Important correction: the training-range dummies stand still, so their bone
matrices are identical frame to frame. "Static" therefore does NOT mean bind
pose -- it only means the owner is not moving. The discriminator must be the
translation bounding box (human proportions) plus the projected landing point,
not the frame-to-frame hash.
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
FOV = 106.1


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
    cands = [int(x, 16) for x in sys.argv[2:]] or [0x3ACBA6CC]

    ok = False
    for attempt in range(6):
        if focus_game():
            ok = True
            break
        time.sleep(1.0)
    if not ok:
        print("cannot focus apex after 6 attempts")
        return
    # verify the foreground really is apex right before capturing
    import ctypes as _c, ctypes.wintypes as _w
    _u = _c.WinDLL("user32")
    _h = _u.GetForegroundWindow()
    _n = _u.GetWindowTextLengthW(_h)
    _b = _c.create_unicode_buffer(_n + 1)
    _u.GetWindowTextW(_h, _b, _n + 1)
    print(f"  foreground: {_b.value!r}")
    if "Apex" not in _b.value:
        print("  foreground is not Apex, aborting")
        return
    time.sleep(0.5)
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

    mb = read_batch([(base + RVA_CAM, 64)])[0]
    m = struct.unpack("<16f", mb)
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    cpos = (m[3], m[7], m[11])
    scale = (W / 2.0) / math.tan(math.radians(FOV) / 2)

    def proj(p):
        rx, ry, rz = p[0]-cpos[0], p[1]-cpos[1], p[2]-cpos[2]
        vx = rx*right[0] + ry*right[1] + rz*right[2]
        vy = rx*up[0] + ry*up[1] + rz*up[2]
        vz = -(rx*fwd[0] + ry*fwd[1] + rz*fwd[2])
        if vz <= 0.1:
            return None
        a = W/2 + (vx/vz)*scale
        b2 = H/2 - (vy/vz)*scale
        if a != a or b2 != b2 or abs(a) > 1e6 or abs(b2) > 1e6:
            return None
        return (int(a), int(b2))

    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    ents = [e for e in ents if e["name"]]

    vis = img.copy()
    for ci, cand in enumerate(cands):
        blob = read_batch([(cand, 0x30 * 120)])[0]
        if not blob:
            print(f"  0x{cand:X}: unreadable")
            continue
        bones = []
        for k in range(len(blob) // 0x30):
            f = struct.unpack_from("<12f", blob, k * 0x30)
            t = (f[3], f[7], f[11])
            if all(x == x and abs(x) < 1e6 for x in t):
                bones.append(t)
        if not bones:
            print(f"  0x{cand:X}: no finite translations")
            continue
        xs = [b[0] for b in bones]
        ys = [b[1] for b in bones]
        zs = [b[2] for b in bones]
        print(f"\n  0x{cand:X}  {len(bones)} bones  "
              f"span=({max(xs)-min(xs):.1f},{max(ys)-min(ys):.1f},"
              f"{max(zs)-min(zs):.1f})")
        col = [(0, 255, 255), (0, 255, 0), (255, 0, 255)][ci % 3]
        for e in ents:
            ex, ey, ez = e["pos"]
            pts = []
            for (bx, by, bz) in bones:
                p = proj((ex+bx, ey+by, ez+bz))
                if p:
                    pts.append(p)
            on = [p for p in pts if 0 <= p[0] < W and 0 <= p[1] < H]
            if not on:
                continue
            print(f"    {e['name'][:16]:18s} ({ex:7.0f},{ey:6.0f},{ez:6.0f}) "
                  f"on={len(on):3d}/{len(pts)}  "
                  f"y {min(p[1] for p in on)}..{max(p[1] for p in on)}")
            for p in on:
                cv2.circle(vis, p, 2, col, -1)

    cv2.imwrite(r"obj\bones_live.png", vis)
    print("\n  wrote obj\\bones_live.png")


if __name__ == "__main__":
    main()
