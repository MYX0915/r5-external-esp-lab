"""focus_calib.py -- bring the game to the foreground ourselves, then capture
and project the entity list with the game's camera matrix.

SetForegroundWindow is refused for a process that does not own the foreground,
so we first send a lone ALT tap, which releases the foreground lock on most
Windows builds, then call SetForegroundWindow and verify it actually took.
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

u32.GetForegroundWindow.restype = wt.HWND
u32.SetForegroundWindow.argtypes = [wt.HWND]
u32.ShowWindow.argtypes = [wt.HWND, ctypes.c_int]
u32.GetWindowTextLengthW.argtypes = [wt.HWND]
u32.GetWindowTextW.argtypes = [wt.HWND, wt.LPWSTR, ctypes.c_int]


def find_apex():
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
    return found[0]


def title_of(h):
    n = u32.GetWindowTextLengthW(h)
    b = ctypes.create_unicode_buffer(n + 1)
    u32.GetWindowTextW(h, b, n + 1)
    return b.value


def focus(h):
    u32.ShowWindow(h, 9)          # SW_RESTORE, also un-minimises
    time.sleep(0.35)
    if u32.GetForegroundWindow() == h:
        return True
    # a lone ALT tap releases the foreground lock
    u32.keybd_event(0x12, 0, 0, 0)
    u32.keybd_event(0x12, 0, 2, 0)
    time.sleep(0.05)
    u32.SetForegroundWindow(h)
    time.sleep(0.5)
    return u32.GetForegroundWindow() == h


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

    h = find_apex()
    if not h:
        print("Apex window not found")
        return
    print(f"apex hwnd 0x{h:X}  {title_of(h)!r}")
    ok = focus(h)
    print(f"foreground now: 0x{u32.GetForegroundWindow():X}  "
          f"title={title_of(u32.GetForegroundWindow())!r}  ok={ok}")
    if not ok:
        print("could not take the foreground; aborting")
        return

    time.sleep(1.2)
    import dxcam
    cam = dxcam.create(region=(0, 0, W, H), output_color="BGR")
    cam.start(target_fps=60, video_mode=True)
    time.sleep(0.5)
    img = None
    for _ in range(60):
        img = cam.get_latest_frame()
        if img is not None:
            break
        time.sleep(0.02)
    if img is None:
        print("capture failed")
        cam.stop(); cam.release()
        return
    print(f"captured, centre mean {img[200:880,480:1440].mean():.1f}")

    b = read_batch([(base + RVA_CAM, 64)])[0]
    m = struct.unpack("<16f", b)
    hh, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(hh))

    vis = img.copy()
    print(f"\nfov={fov}")
    n = 0
    for e in ents:
        r, vz = project(m, e["pos"], fov)
        if not r:
            continue
        x, y = int(r[0]), int(r[1])
        if not (-400 < x < W+400 and -400 < y < H+400):
            continue
        cv2.drawMarker(vis, (x, y), (0, 255, 255), cv2.MARKER_CROSS, 28, 2)
        cv2.putText(vis, f"{e['name'][:10]} {vz:.0f}", (x+9, y-6),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.6, (0, 255, 255), 1)
        print(f"  {e['name'][:18]:20s} d={vz:7.0f} -> ({x:5d},{y:5d})")
        n += 1

    cv2.imwrite(r"obj\focus_calib.png", vis)
    cam.stop(); cam.release()
    print(f"\n  {n} projected, wrote obj\\focus_calib.png")


if __name__ == "__main__":
    main()
