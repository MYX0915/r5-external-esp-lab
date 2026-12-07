"""bones_final.py -- project the animated bone array onto the entities.

0x2733CFC0 holds a proper matrix3x4 array: bone 0 is the identity at the
origin, every row is unit length, and the whole block changes every frame, so
it is the per-frame animated skeleton. Its translations live in model space
(root at 0,0,0), so the block is translated onto an entity origin before
projecting.

Several placement hypotheses are tried because the model-space axis convention
is not yet pinned down; the one whose joints straddle the entity vertically is
the right one.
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
    blob = read_batch([(SKEL, 0x30 * NBONE)])[0]
    if not blob:
        print("cannot read skeleton")
        return
    bones = []
    for k in range(len(blob) // 0x30):
        f = struct.unpack_from("<12f", blob, k * 0x30)
        bones.append((f[3], f[7], f[11]))
    zs = [b[2] for b in bones]
    xs = [b[0] for b in bones]
    ys = [b[1] for b in bones]
    print(f"skeleton {len(bones)} bones")
    print(f"  model space X {min(xs):7.1f}..{max(xs):7.1f}")
    print(f"  model space Y {min(ys):7.1f}..{max(ys):7.1f}")
    print(f"  model space Z {min(zs):7.1f}..{max(zs):7.1f}")

    m = struct.unpack("<16f", read_batch([(base + RVA_CAM, 64)])[0])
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
    cols = [(0, 255, 255), (0, 255, 0), (255, 0, 255), (255, 255, 0)]
    # hypotheses: (label, map model -> world offset)
    #  A: root at entity origin, model Z is up
    #  B: root at entity origin, model Z down (negate)
    #  C: model Z is up, entity origin is the middle of the body
    hyps = [
        ("A z-up root@origin", lambda b, e: (e[0]+b[0], e[1]+b[1], e[2]+b[2])),
        ("B z-flip root@origin", lambda b, e: (e[0]+b[0], e[1]+b[1], e[2]-b[2])),
    ]
    for hi, (label, fn) in enumerate(hyps):
        col = cols[hi % len(cols)]
        best = None
        for e in ents:
            pts = [project(m, fn(b, e["pos"])) for b in bones]
            on = [p for p in pts if p and 0 <= p[0] < W and 0 <= p[1] < H]
            if len(on) < 20:
                continue
            ys2 = [p[1] for p in on]
            hgt = max(ys2) - min(ys2)
            print(f"  {label}  {e['name'][:14]:16s} on={len(on):3d} "
                  f"screen height={hgt:6.0f}px")
            if best is None or len(on) > best[0]:
                best = (len(on), e, pts)
        if best:
            _, e, pts = best
            for p in pts:
                if p and 0 <= p[0] < W and 0 <= p[1] < H:
                    cv2.circle(vis, (int(p[0]), int(p[1])), 2, col, -1)
            cv2.putText(vis, label, (10, 60 + hi * 22), 
                        cv2.FONT_HERSHEY_SIMPLEX, 0.6, col, 1)

    cv2.imwrite(r"obj\bones_final.png", vis)
    print("\n  wrote obj\\bones_final.png")


if __name__ == "__main__":
    main()
