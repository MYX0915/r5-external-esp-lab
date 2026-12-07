"""bones_w2s.py -- place the discovered skeleton at each entity and project it.

The candidate at 0x3AA3A6CC is a 104-bone bind-pose skeleton in model space:
the head bones cluster at the top centre, the feet split left and right, and
every matrix is a proper rotation.

Model space means the skeleton carries no world transform, so it is translated
onto an entity origin and then projected with the camera matrix. If the dots
land on the character on screen, the bone array is the real one.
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

SKEL = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x3AA3A6CC


def cam_matrix(base):
    b = read_batch([(base + RVA_CAM, 64)])[0]
    return struct.unpack("<16f", b) if b else None


def project(m, p):
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    pos = (m[3], m[7], m[11])
    rx, ry, rz = p[0]-pos[0], p[1]-pos[1], p[2]-pos[2]
    vx = rx*right[0] + ry*right[1] + rz*right[2]
    vy = rx*up[0] + ry*up[1] + rz*up[2]
    vz = -(rx*fwd[0] + ry*fwd[1] + rz*fwd[2])
    if vz <= 0.1:
        return None
    s = (W / 2.0) / math.tan(math.radians(106.1) / 2)
    return (W/2 + (vx/vz)*s, H/2 - (vy/vz)*s)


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
    n = 104
    blob = read_batch([(SKEL, 0x30 * n)])[0]
    if not blob:
        print("cannot read skeleton")
        return
    bones = []
    for k in range(len(blob) // 0x30):
        f = struct.unpack_from("<12f", blob, k * 0x30)
        bones.append((f[3], f[7], f[11]))
    print(f"skeleton 0x{SKEL:X}  {len(bones)} bones")

    # feet anchor: lowest Z among the bones
    foot = min(bones, key=lambda b: b[2])
    print(f"foot anchor ({foot[0]:.1f},{foot[1]:.1f},{foot[2]:.1f})")

    m = cam_matrix(base)
    if not m:
        print("cannot read camera")
        return

    if not focus_game():
        print("cannot focus apex")
        return
    time.sleep(0.7)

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

    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    vis = img.copy()
    drawn = 0
    for e in ents:
        ex, ey, ez = e["pos"]
        pts = []
        for (bx, by, bz) in bones:
            # translate the bind pose so the feet sit on the entity origin
            wx = ex + (bx - foot[0])
            wy = ey + (by - foot[1])
            wz = ez + (bz - foot[2])
            r = project(m, (wx, wy, wz))
            pts.append(r)
        onscreen = [p for p in pts if p and 0 <= p[0] < W and 0 <= p[1] < H]
        if len(onscreen) < 20:
            continue
        for p in pts:
            if p and 0 <= p[0] < W and 0 <= p[1] < H:
                cv2.circle(vis, (int(p[0]), int(p[1])), 2, (0, 255, 255), -1)
        cv2.putText(vis, e["name"][:12], (int(onscreen[0][0]), int(onscreen[0][1]) - 8),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 255, 255), 1)
        drawn += 1
        print(f"  {e['name'][:16]:18s} origin=({ex:.0f},{ey:.0f},{ez:.0f}) "
              f"onscreen={len(onscreen)}/{len(pts)}")

    cv2.imwrite(r"obj\bones_w2s.png", vis)
    print(f"\n  drew {drawn} skeletons -> obj\\bones_w2s.png")


if __name__ == "__main__":
    main()
