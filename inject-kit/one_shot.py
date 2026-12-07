"""one_shot.py -- scan, filter, project and capture in a single pass.

Keeps capture cost minimal: one frame, JPEG output, and the projection is drawn
from the bone array that best matches human proportions. The static/dynamic
hash test is deliberately not used as a discriminator -- the training-range
dummies do not move, so their live bone matrices are also frame-identical.
"""

import ctypes
import ctypes.wintypes as wt
import math
import os
import struct
import sys
import time

import cv2
import numpy as np

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch, send
from shm_entities import open_shm, read_entities

k32 = ctypes.WinDLL("kernel32")
u32 = ctypes.WinDLL("user32", use_last_error=True)
RVA_CAM = 0x6376390
W, H = 1920, 1080
FOV = 106.1
SCANMAT = r"C:\ProgramData\sc_scanmat.txt"


def dot(a, b):
    return a[0]*b[0] + a[1]*b[1] + a[2]*b[2]


def is_rot(f, eps=0.05):
    r0, r1, r2 = f[0:3], f[4:7], f[8:11]
    if not all(0.95 < dot(r, r) < 1.05 for r in (r0, r1, r2)):
        return False
    return (abs(dot(r0, r1)) < eps and abs(dot(r0, r2)) < eps
            and abs(dot(r1, r2)) < eps)


def run_scanmat(min_count=50, timeout=150):
    try:
        os.remove(SCANMAT)
    except OSError:
        pass
    t0 = time.time()
    send(f"scanmat {min_count}\r\n")
    while time.time() - t0 < timeout:
        time.sleep(1.0)
        if os.path.exists(SCANMAT) and os.path.getmtime(SCANMAT) >= t0:
            txt = open(SCANMAT, encoding="utf-8", errors="replace").read()
            if "found=" in txt:
                break
    cands = []
    for line in txt.splitlines():
        if line.startswith("cand="):
            p = line.split()
            cands.append((int(p[0].split("0x")[1], 16),
                          int(p[1].split("=")[1])))
    return cands


def human_score(blob):
    """return (ok, span, nrots) for a candidate block"""
    n = len(blob) // 0x30
    if n < 40:
        return None
    ts = []
    rots = 0
    for k in range(n):
        f = struct.unpack_from("<12f", blob, k * 0x30)
        if is_rot(f):
            rots += 1
        t = (f[3], f[7], f[11])
        if all(x == x and abs(x) < 1e6 for x in t):
            ts.append(t)
    if len(ts) < 40 or rots / n < 0.95:
        return None
    sx = max(t[0] for t in ts) - min(t[0] for t in ts)
    sy = max(t[1] for t in ts) - min(t[1] for t in ts)
    sz = max(t[2] for t in ts) - min(t[2] for t in ts)
    longest = max(sx, sy, sz)
    shortest = min(sx, sy, sz)
    if not (55 <= longest <= 140 and shortest >= 25):
        return None
    mz = min(t[2] for t in ts)
    return (sx, sy, sz, n, rots, ts, mz)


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

    print("== scanmat ==")
    cands = run_scanmat(50)
    print(f"  candidates: {len(cands)}")

    goods = []
    for addr, cnt in cands:
        blob = read_batch([(addr, 0x30 * min(cnt, 200))])[0]
        if not blob:
            continue
        r = human_score(blob)
        if r:
            goods.append((addr, r))
            sx, sy, sz, n, rots, _, _mz = r
            print(f"  0x{addr:08X} n={n:3d} rot={rots}/{n} "
                  f"span=({sx:6.1f},{sy:6.1f},{sz:6.1f})  HUMAN")
    if not goods:
        print("  no human-shaped candidate")
        return
    forced = None
    for a in sys.argv[2:]:
        forced = int(a, 16)
    if forced:
        for a, r in goods:
            if a == forced:
                addr, (sx, sy, sz, n, rots, ts, mz) = a, r
                break
        else:
            print(f'  forced candidate 0x{forced:X} not in human list')
            return
    else:
        addr, (sx, sy, sz, n, rots, ts, mz) = max(goods, key=lambda g: g[1][4])
    print(f"  model min z = {mz:.1f} (anchoring lowest bone to entity origin)")
    print(f"\n  pick 0x{addr:X}  n={n}  span=({sx:.0f},{sy:.0f},{sz:.0f})")

    ok = False
    for i in range(20):
        if focus_game():
            ok = True
            break
        time.sleep(1.0)
    if not ok:
        print("  cannot focus apex after 20 attempts")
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
        print("  capture failed")
        return

    mb = read_batch([(base + RVA_CAM, 64)])[0]
    m = struct.unpack("<16f", mb)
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
        ex, ey, ez = e["pos"]
        ya = read_batch([(e.get("addr") or e.get("inst") or 0, 4)])[0] if (e.get("addr") or e.get("inst")) else None
        b_yaw = read_batch([((e.get("addr") or e.get("inst")) + 0x38C, 12)])[0]
        yaw = None
        if b_yaw:
            v = struct.unpack("<3f", b_yaw)
            if v[1] == v[1] and abs(v[1]) < 1000:
                yaw = math.radians(v[1])
        if yaw is None:
            pts = [proj((ex+b[0], ey+b[1], ez+(b[2]-mz))) for b in ts]
        else:
            cy, sy2 = math.cos(yaw), math.sin(yaw)
            pts = [proj((ex + b[0]*cy - b[1]*sy2,
                         ey + b[0]*sy2 + b[1]*cy,
                         ez + (b[2]-mz))) for b in ts]
        on = [p for p in pts if p and 0 <= p[0] < W and 0 <= p[1] < H]
        if len(on) < 20:
            continue
        ys = [p[1] for p in on]
        xs = [p[0] for p in on]
        print(f"  {e['name'][:16]:18s} ({ex:7.0f},{ey:6.0f},{ez:6.0f}) "
              f"on={len(on):3d}  x {min(xs)}..{max(xs)}  y {min(ys)}..{max(ys)}")
        for p in on:
            cv2.circle(vis, p, 2, (0, 255, 255), -1)

    cv2.imwrite(r"obj\one_shot.jpg", vis, [cv2.IMWRITE_JPEG_QUALITY, 85])
    print("  wrote obj\\one_shot.jpg")


if __name__ == "__main__":
    main()
