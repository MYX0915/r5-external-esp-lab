"""skel9_shot.py -- one-frame verification of the named 9-line skeleton.

Facts established by the probes in this session:
  * entity+0xFD0 -> mid (per entity), mid+0x08 -> studiohdr (shared per model)
  * the animated bone array is a per-entity heap buffer, ~46 real matrix3x4
    entries followed by identity padding
  * the array already carries the entity's orientation: the direction of
    row1 = (m[4], m[6]) in the XZ plane equals the entity yaw from 0x390
  * translations are world units relative to the entity origin, feet at z=0

Bone indices are the studiohdr name order shifted by two:
    0 ... 2   misc/camera rig
    3   def_c_hip        4-6  spineA/B/C
    10  def_c_neckB      11   def_c_head
    12/13/15/17  l_clav/shoulder/elbow/wrist
    19/20/22/24  r_clav/shoulder/elbow/wrist
    26/27/28/44  l_thigh/knee/ankle/ball
    29/30/31/45  r_thigh/knee/ankle/ball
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

u32 = ctypes.WinDLL("user32", use_last_error=True)
k32 = ctypes.WinDLL("kernel32")
RVA_CAM = 0x6376390
W, H = 1920, 1080
FOV = 106.1
STEPS = 0x30
SCANMAT = r"C:\ProgramData\sc_scanmat.txt"

IDX = dict(hip=3, spineA=4, spineC=6, neck=10, head=11,
           l_sho=13, l_elb=15, l_wri=17,
           r_sho=20, r_elb=22, r_wri=24,
           l_thi=26, l_knee=27, l_ank=28, l_ball=44,
           r_thi=29, r_knee=30, r_ank=31, r_ball=45)

LINES = [("neck", "hip"),
         ("l_sho", "l_elb"), ("l_elb", "l_wri"),
         ("r_sho", "r_elb"), ("r_elb", "r_wri"),
         ("l_thi", "l_knee"), ("l_knee", "l_ank"),
         ("r_thi", "r_knee"), ("r_knee", "r_ank")]


def module_base():
    last = None
    for line in open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
                     errors="replace"):
        if "feed scan" in line and "mb=0x" in line:
            last = line
    return int(last.split("mb=0x")[1].split()[0], 16)


def run_scanmat(min_count=40, timeout=90):
    try:
        os.remove(SCANMAT)
    except OSError:
        pass
    t0 = time.time()
    send(f"scanmat {min_count}\r\n")
    txt = ""
    while time.time() - t0 < timeout:
        time.sleep(0.7)
        if os.path.exists(SCANMAT) and os.path.getmtime(SCANMAT) >= t0:
            txt = open(SCANMAT, encoding="utf-8", errors="replace").read()
            if "found=" in txt:
                break
    out = []
    for line in txt.splitlines():
        if line.startswith("cand="):
            p = line.split()
            out.append(int(p[0].split("0x")[1], 16))
    return out


def load_array(addr, maxb=80):
    """returns list of (idx, translation, yaw_estimate) for real bones"""
    blob = read_batch([(addr, STEPS * maxb)])[0]
    if not blob:
        return []
    mats = []
    for k in range(len(blob) // STEPS):
        f = struct.unpack_from("<12f", blob, k * STEPS)
        r0 = np.array(f[0:3])
        r1 = np.array(f[4:7])
        if not (0.85 < np.linalg.norm(r0) < 1.15 and
                0.85 < np.linalg.norm(r1) < 1.15):
            break
        mats.append(f)
    return mats


def yaw_of(mats):
    """entity yaw baked into the array, recovered from row1's XZ direction"""
    if len(mats) < 12:
        return None
    f = mats[11]
    if abs(f[4]) < 1e-6 and abs(f[6]) < 1e-6:
        f = mats[3]
    return math.degrees(math.atan2(f[6], f[4])) % 360.0


def humanoid(mats):
    """a real character skeleton: 40..80 real bones, feet at z~0, head ~55-70"""
    n = len(mats)
    if not (40 <= n <= 80):
        return False
    t = np.array([[f[3], f[7], f[11]] for f in mats])
    z = t[:, 2]
    if z.max() < 55 or z.max() > 75:
        return False
    if abs(z.min()) > 3:
        return False
    body = t[(z > z.max() * 0.2)]
    if np.ptp(body[:, 0]) > 45 or np.ptp(body[:, 1]) > 45:
        return False
    return True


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
    time.sleep(0.25)
    if u32.GetForegroundWindow() != h:
        u32.keybd_event(0x12, 0, 0, 0)
        u32.keybd_event(0x12, 0, 2, 0)
        time.sleep(0.05)
        u32.SetForegroundWindow(h)
        time.sleep(0.5)
    return u32.GetForegroundWindow() == h


def main():
    base = module_base()
    print(f"module base 0x{base:X}")

    print("== scanmat 40 ==")
    cands = run_scanmat(40)
    print(f"  {len(cands)} candidates")

    arrays = {}
    for a in cands:
        m = load_array(a)
        if not humanoid(m):
            continue
        y = yaw_of(m)
        arrays[a] = (m, y)
        t = np.array([[f[3], f[7], f[11]] for f in m])
        print(f"  0x{a:08X}  bones={len(m)}  yaw={y:6.1f}  "
              f"z 0..{t[:,2].max():.1f}  xy span "
              f"{np.ptp(t[:,0]):.0f}x{np.ptp(t[:,1]):.0f}  SKELETON")
    if not arrays:
        print("  no skeleton candidates")
        return

    if not focus_game():
        print("  cannot focus apex")
        return
    time.sleep(0.35)
    import dxcam
    cam = dxcam.create(region=(0, 0, W, H), output_color="BGR")
    cam.start(target_fps=30, video_mode=True)
    time.sleep(0.3)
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
    img = img.copy()

    mh = struct.unpack("<16f", read_batch([(base + RVA_CAM, 64)])[0])
    right = np.array([mh[0], mh[4], mh[8]])
    up = np.array([mh[1], mh[5], mh[9]])
    fwd = np.array([mh[2], mh[6], mh[10]])
    cpos = np.array([mh[3], mh[7], mh[11]])
    sc = (W / 2.0) / math.tan(math.radians(FOV) / 2)

    def proj(p):
        r = np.asarray(p, float) - cpos
        vx, vy, vz = r @ right, r @ up, -(r @ fwd)
        if vz <= 1.0:
            return None
        return (int(W / 2 + vx / vz * sc), int(H / 2 - vy / vz * sc))

    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    used = set()
    for e in ents:
        if not e["name"] or e["name"].startswith("prop"):
            continue
        q = read_batch([(e["inst"] + 0x390, 12)])[0]
        if not q:
            continue
        eyaw = struct.unpack("<3f", q)[1]
        best, bd = None, 1e9
        for a, (m, ay) in arrays.items():
            if a in used:
                continue
            d = abs((ay - eyaw + 180) % 360 - 180)
            if d < bd:
                bd, best = d, a
        if best is None or bd > 12:
            print(f"  {e['name'][:14]:16s} yaw={eyaw:6.1f}  no array "
                  f"(closest {bd:.1f} deg)")
            continue
        used.add(best)
        mats = arrays[best][0]
        o = np.array(e["pos"], float)
        pts = {}
        for k, i in IDX.items():
            f = mats[i]
            pts[k] = (o[0] + f[3], o[1] + f[7], o[2] + f[11])
        sp = {k: proj(v) for k, v in pts.items()}
        if sum(1 for v in sp.values() if v) < 8:
            continue
        print(f"  {e['name'][:14]:16s} yaw={eyaw:6.1f} -> 0x{best:X} "
              f"(d={bd:.1f})  box y {min(v[1] for v in sp.values() if v)}.."
              f"{max(v[1] for v in sp.values() if v)}")
        for na, nb in LINES:
            if sp[na] and sp[nb]:
                cv2.line(img, sp[na], sp[nb], (0, 255, 0), 2)
        if sp["head"]:
            hp = proj((o[0] + mats[11][3], o[1] + mats[11][7],
                       o[2] + mats[11][11] + 6))
            r = 7
            if hp:
                cv2.circle(img, ((sp["head"][0]+hp[0])//2,
                                 (sp["head"][1]+hp[1])//2), r,
                           (0, 255, 0), 2)
        # reference box from the entity origin
        pb = proj(o)
        pt = proj(o + np.array([0, 0, 68.0]))
        if pb and pt:
            cv2.rectangle(img, (pb[0] - 18, pt[1]), (pb[0] + 18, pb[1]),
                          (0, 200, 255), 1)

    cv2.imwrite(r"obj\skel9_check.jpg", img, [cv2.IMWRITE_JPEG_QUALITY, 88])
    print("  wrote obj\\skel9_check.jpg")


if __name__ == "__main__":
    main()
