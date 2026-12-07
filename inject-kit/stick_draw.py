"""stick_draw.py -- draw a stick figure using the real bone bounding box.

Point-cloud clustering keeps landing on dense finger clusters, so the stick
figure is built the simple way: take the bounding box of the actual bone
positions (much tighter than the entity AABB), place the 14 joints at fixed
fractions inside it, rotate by the entity yaw, and project.

This keeps the good parts -- real extent, real position, real orientation --
without depending on bone indexing or parent relations.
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
YAW_OFFSET = float(__import__("os").environ.get("YAW_OFF", "90"))

# fractions inside the bone bounding box: (x, y_forward, z_up)
JOINTS = {
    "head":   (0.50, 0.50, 0.96),
    "neck":   (0.50, 0.50, 0.86),
    "chest":  (0.50, 0.50, 0.74),
    "pelvis": (0.50, 0.50, 0.52),
    "l_sho":  (0.36, 0.50, 0.80),
    "r_sho":  (0.64, 0.50, 0.80),
    "l_elb":  (0.30, 0.50, 0.66),
    "r_elb":  (0.70, 0.50, 0.66),
    "l_hand": (0.26, 0.50, 0.52),
    "r_hand": (0.74, 0.50, 0.52),
    "l_hip":  (0.43, 0.50, 0.50),
    "r_hip":  (0.57, 0.50, 0.50),
    "l_knee": (0.42, 0.50, 0.27),
    "r_knee": (0.58, 0.50, 0.27),
    "l_foot": (0.41, 0.50, 0.02),
    "r_foot": (0.59, 0.50, 0.02),
}
EDGES = [("head", "neck"), ("neck", "chest"), ("chest", "pelvis"),
         ("neck", "l_sho"), ("l_sho", "l_elb"), ("l_elb", "l_hand"),
         ("neck", "r_sho"), ("r_sho", "r_elb"), ("r_elb", "r_hand"),
         ("pelvis", "l_hip"), ("l_hip", "l_knee"), ("l_knee", "l_foot"),
         ("pelvis", "r_hip"), ("r_hip", "r_knee"), ("r_knee", "r_foot")]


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
        time.sleep(0.6)
    return u32.GetForegroundWindow() == h


def main():
    base = int(sys.argv[1], 16)
    bone_addr = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x2733CFC0

    blob = read_batch([(bone_addr, 0x30 * 140)])[0]
    if not blob:
        print("bone array unreadable")
        return
    pts = []
    for k in range(len(blob)//0x30):
        f = struct.unpack_from("<12f", blob, k*0x30)
        t = (f[3], f[7], f[11])
        if all(x == x and abs(x) < 1e5 for x in t):
            pts.append(t)
    # percentile bbox: weapons, capes and attachment bones sit far outside the
    # body and would otherwise inflate the box to twice the human width
    def pct(vals, q):
        v = sorted(vals)
        i = max(0, min(len(v)-1, int(len(v)*q)))
        return v[i]

    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    zs = [p[2] for p in pts]
    LO, HI = 0.10, 0.90
    bx0, bx1 = pct(xs, LO), pct(xs, HI)
    by0, by1 = pct(ys, LO), pct(ys, HI)
    bz0, bz1 = min(zs), pct(zs, 0.98)   # height uses the true extremes
    print(f"  bone bbox  x {bx0:.1f}..{bx1:.1f}  "
          f"y {by0:.1f}..{by1:.1f}  z {bz0:.1f}..{bz1:.1f}")
    print(f"  size ({bx1-bx0:.1f}, {by1-by0:.1f}, {bz1-bz0:.1f})")
    ENT_H = 72.0                       # 驱动 AABB 使用的角色高度
    K = ENT_H / (bz1 - bz0) if (bz1 - bz0) > 1 else 1.0
    print(f"  bone height {bz1-bz0:.1f} -> entity height {ENT_H:.0f}  scale {K:.4f}")
    # 缩放并把最低点对齐到实体原点
    bz0s = bz0 * K
    bz1s = bz1 * K
    bx0 *= K; bx1 *= K; by0 *= K; by1 *= K

    ok = False
    for _ in range(20):
        if focus_game():
            ok = True
            break
        time.sleep(1.0)
    if not ok:
        print("cannot focus apex")
        return
    time.sleep(0.4)
    import dxcam
    cam = dxcam.create(region=(0, 0, W, H), output_color="BGR")
    cam.start(target_fps=30, video_mode=True)
    time.sleep(0.35)
    img = None
    for _ in range(30):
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
    sc = (W / 2.0) / math.tan(math.radians(FOV) / 2)

    def proj(p):
        rx, ry, rz = p[0]-cpos[0], p[1]-cpos[1], p[2]-cpos[2]
        vx = rx*right[0] + ry*right[1] + rz*right[2]
        vy = rx*up[0] + ry*up[1] + rz*up[2]
        vz = -(rx*fwd[0] + ry*fwd[1] + rz*fwd[2])
        if vz <= 0.1:
            return None
        a = W/2 + (vx/vz)*sc
        b2 = H/2 - (vy/vz)*sc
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
    for e in ents:
        a = e.get("addr") or e.get("inst")
        if not a:
            continue
        ab = read_batch([(a + 0x390, 12)])[0]
        yaw = 0.0
        if ab:
            v = struct.unpack("<3f", ab)
            if v[1] == v[1] and abs(v[1]) < 1000:
                yaw = math.radians(v[1] + YAW_OFFSET)
        cy, sy = math.cos(yaw), math.sin(yaw)

        ex, ey, ez = e["pos"]
        pts2d = {}
        for name, (fx, fy, fz) in JOINTS.items():
            lx = bx0 + fx*(bx1-bx0)
            ly = by0 + fy*(by1-by0)
            lz = bz0s + fz*(bz1s-bz0s) - bz0s   # 0..ENT_H
            wx = ex + lx*cy - ly*sy
            wy = ey + lx*sy + ly*cy
            wz = ez + lz
            pts2d[name] = proj((wx, wy, wz))

        drawn = 0
        for a2, b2 in EDGES:
            pa, pb = pts2d.get(a2), pts2d.get(b2)
            if not pa or not pb:
                continue
            if not (0 <= pa[0] < W and 0 <= pa[1] < H):
                continue
            cv2.line(vis, pa, pb, (0, 255, 255), 2)
            drawn += 1
        if drawn:
            print(f"  {e['name'][:16]:18s} yaw={math.degrees(yaw):7.1f}  "
                  f"edges={drawn}")

    cv2.imwrite(r"obj\stick.jpg", vis, [cv2.IMWRITE_JPEG_QUALITY, 85])
    print("  wrote obj\\stick.jpg")


if __name__ == "__main__":
    main()
