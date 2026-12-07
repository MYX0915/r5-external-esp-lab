"""fit_w2s.py -- fit the projection scale using YOLO boxes as ground truth.

YOLO gives exact screen boxes. Each box corresponds to one entity in the
shared-memory list. Pairing box bottom-centre (the feet) with the projected
entity position lets a least-squares fit recover the pixel scale, instead of
eyeballing coordinates off a downscaled preview.

    sx = W/2 + (vx/vz) * S
    sy = H/2 - (vy/vz) * S * ky     (ky allows a vertical bias to show up)

With S known:  fovX = 2 * atan((W/2) / S)
"""

import ctypes
import ctypes.wintypes as wt
import math
import struct
import sys
import time

import cv2
import numpy as np
import onnxruntime as ort

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities
sys.path.insert(0, r'E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll')
from yolo_esp import letterbox_blob, nms, MODEL

k32 = ctypes.WinDLL("kernel32")
u32 = ctypes.WinDLL("user32", use_last_error=True)
RVA_CAM = 0x6376390
W, H = 1920, 1080


def focus_apex():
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


def detect(img, conf=0.25):
    so = ort.SessionOptions()
    so.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
    so.intra_op_num_threads = 1
    s = ort.InferenceSession(MODEL, so,
                             providers=["DmlExecutionProvider",
                                        "CPUExecutionProvider"])
    n = s.get_inputs()[0].name
    s.run(None, {n: np.zeros((1, 3, 640, 640), np.float32)})
    blob, scale, px, py = letterbox_blob(img, 640)
    out = s.run(None, {n: blob})[0]
    pred = out[0].T
    nc = pred.shape[1] - 4
    cs = pred[:, 4:4 + nc]
    cid = cs.argmax(1)
    cf = cs.max(1)
    m = cf >= conf
    res = []
    if m.any():
        p = pred[m]
        c = cid[m]
        sc = cf[m]
        cx, cy, bw, bh = p[:, 0], p[:, 1], p[:, 2], p[:, 3]
        x0 = (cx - bw/2 - px) / scale
        y0 = (cy - bh/2 - py) / scale
        x1 = (cx + bw/2 - px) / scale
        y1 = (cy + bh/2 - py) / scale
        boxes = np.stack([x0, y0, x1, y1], 1)
        keep = []
        for k in range(nc):
            idx = np.where(c == k)[0]
            if idx.size:
                keep.extend(idx[nms(boxes[idx], sc[idx], 0.5)].tolist())
        res = [(float(boxes[j][0]), float(boxes[j][1]),
                float(boxes[j][2]), float(boxes[j][3])) for j in keep]
    return res


def main():
    base = int(sys.argv[1], 16)
    if not focus_apex():
        print("cannot focus apex")
        return
    time.sleep(0.8)
    img = grab()
    if img is None:
        print("capture failed")
        return

    b = read_batch([(base + RVA_CAM, 64)])[0]
    m = struct.unpack("<16f", b)
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    pos = (m[3], m[7], m[11])

    hh, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(hh))

    boxes = detect(img)
    print(f"YOLO boxes: {len(boxes)}   entities: {len(ents)}")

    # normalised camera coords per entity
    ent_nc = []
    for e in ents:
        rx, ry, rz = (e["pos"][0]-pos[0], e["pos"][1]-pos[1],
                      e["pos"][2]-pos[2])
        vx = rx*right[0] + ry*right[1] + rz*right[2]
        vy = rx*up[0] + ry*up[1] + rz*up[2]
        vz = -(rx*fwd[0] + ry*fwd[1] + rz*fwd[2])
        if vz <= 0.1:
            continue
        ent_nc.append((e["name"], e["pos"], vx/vz, vy/vz, vz))

    # pair each box with the entity whose predicted position is closest
    # (using a provisional scale, any scale works for pairing since it only
    #  changes the magnitude, not the ordering much)
    S0 = 960 / math.tan(math.radians(90) / 2)
    pairs = []
    for (x0, y0, x1, y1) in boxes:
        fx = (x0 + x1) / 2
        fy = y1
        best = None
        for name, wp, nx, ny, vz in ent_nc:
            px_ = W/2 + nx * S0
            py_ = H/2 - ny * S0
            d = math.hypot(px_ - fx, py_ - fy)
            if best is None or d < best[0]:
                best = (d, name, wp, nx, ny, vz)
        if best:
            pairs.append((best, fx, fy))

    print(f"\npairs: {len(pairs)}")
    sx_num = sx_den = 0.0
    sy_num = sy_den = 0.0
    for (d, name, wp, nx, ny, vz), fx, fy in pairs:
        print(f"  {name[:16]:18s} box feet=({fx:6.0f},{fy:6.0f})  "
              f"nx={nx:+.4f} ny={ny:+.4f}  d={vz:6.0f}  pairdist={d:5.0f}")
        if abs(nx) > 0.02:
            sx_num += nx * (fx - W/2)
            sx_den += nx * nx
        if abs(ny) > 0.02:
            sy_num += ny * (H/2 - fy)
            sy_den += ny * ny

    if sx_den > 0:
        Sx = sx_num / sx_den
        print(f"\n  fitted scale_x = {Sx:8.1f}  -> fovX = "
              f"{2*math.degrees(math.atan((W/2)/Sx)):.2f} deg")
    if sy_den > 0:
        Sy = sy_num / sy_den
        print(f"  fitted scale_y = {Sy:8.1f}  -> fovY = "
              f"{2*math.degrees(math.atan((H/2)/Sy)):.2f} deg")
    if sx_den > 0 and sy_den > 0:
        print(f"  scale_y/scale_x = {Sy/Sx:.4f}  "
              f"(pinhole expects {(H/2)/(W/2):.4f})")

    vis = img.copy()
    for (x0, y0, x1, y1) in boxes:
        cv2.rectangle(vis, (int(x0), int(y0)), (int(x1), int(y1)),
                      (0, 0, 255), 1)
    for (d, name, wp, nx, ny, vz), fx, fy in pairs:
        cv2.drawMarker(vis, (int(W/2 + nx*S0), int(H/2 - ny*S0)),
                       (0, 255, 255), cv2.MARKER_CROSS, 20, 2)
    cv2.imwrite(r"obj\fit_pairs.png", vis)
    print("\n  wrote obj\\fit_pairs.png")


if __name__ == "__main__":
    main()

