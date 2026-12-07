"""self_calib.py -- calibrate FOV using the local player's own model.

findlocal reports two positions:
    cam  eye position  (entity + 0x1F78)
    org  feet position (entity + 0x376C), eye height is 62 units above it

If the local player's model is visible on screen, projecting org with the
game's own camera matrix must land on the bottom-centre of that model. That
gives a ground-truth pair for solving the field of view.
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
from probe_bones import read_batch

k32 = ctypes.WinDLL("kernel32")
RVA_CAM = 0x6376390
REQ = r"C:\ProgramData\sc_req.txt"
REQ_TMP = r"C:\ProgramData\sc_req.tmp"
W, H = 1920, 1080


def findlocal():
    out = r"C:\ProgramData\sc_findlocal.txt"
    try:
        os.remove(out)
    except OSError:
        pass
    with open(REQ_TMP, "w", encoding="ascii", newline="") as f:
        f.write("findlocal\r\n")
    os.replace(REQ_TMP, REQ)
    for _ in range(120):
        time.sleep(0.05)
        if os.path.exists(out):
            txt = open(out, encoding="utf-8", errors="replace").read()
            if "idx=" in txt:
                return txt
    return ""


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


def project(m, p, fov_x):
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    pos = (m[3], m[7], m[11])
    rx, ry, rz = p[0] - pos[0], p[1] - pos[1], p[2] - pos[2]
    vx = rx * right[0] + ry * right[1] + rz * right[2]
    vy = rx * up[0] + ry * up[1] + rz * up[2]
    vz = -(rx * fwd[0] + ry * fwd[1] + rz * fwd[2])
    if vz <= 0.01:
        return None, vz
    t = math.tan(math.radians(fov_x) / 2)
    return (W / 2 + (vx / vz) * (W / 2) / t,
            H / 2 - (vy / vz) * (W / 2) / t), vz


def main():
    base = int(sys.argv[1], 16)
    img = grab()
    txt = findlocal()
    print(txt.strip()[:160])

    loc = txt.split()
    cam = org = None
    inst = None
    for tok in loc:
        if tok.startswith("cam=("):
            cam = tuple(float(x) for x in tok[5:-1].split(","))
        elif tok.startswith("org=("):
            org = tuple(float(x) for x in tok[5:-1].split(","))
        elif tok.startswith("inst=0x"):
            inst = int(tok[7:], 16)
    if not org:
        print("no org from findlocal")
        return
    print(f"inst 0x{inst:X}  cam {cam}  org {org}")

    b = read_batch([(base + RVA_CAM, 64)])[0]
    m = struct.unpack("<16f", b)
    mpos = (m[3], m[7], m[11])
    print(f"matrix translation ({mpos[0]:.1f},{mpos[1]:.1f},{mpos[2]:.1f})")
    print(f"findlocal cam      ({cam[0]:.1f},{cam[1]:.1f},{cam[2]:.1f})")

    if img is None:
        print("capture failed")
        return

    vis = img.copy()
    # mark the eye and feet positions at several FOV guesses
    for fov in (70, 80, 90, 100, 110):
        r, vz = project(m, org, fov)
        if r is None:
            print(f"  fov {fov}: behind (vz={vz:.1f})")
            continue
        x, y = int(r[0]), int(r[1])
        col = (0, 255, 255)
        cv2.drawMarker(vis, (x, y), col, cv2.MARKER_CROSS, 20, 2)
        cv2.putText(vis, f"{fov}", (x + 6, y - 4),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.5, col, 1)
        print(f"  fov {fov:5.1f} -> feet ({x},{y})  vz={vz:.1f}")

    cv2.imwrite(r"obj\self_calib.png", vis)
    print("  wrote obj\\self_calib.png")


if __name__ == "__main__":
    main()
