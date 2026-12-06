"""esp_detector.py -- YOLO screen-space ESP detector

Capture the Apex client area with dxcam, run the ONNX model on DirectML,
NMS the boxes and publish them to a named shared memory section that the
D3D11 overlay (inject-kit/bin/ovl.exe -yolo) reads and draws.

Why this beats memory reading:
  YOLO outputs screen pixel coordinates directly, so there is no camera
  reconstruction, no view matrix, no FOV calibration and no entity offsets.
  It is inherently aligned at any resolution.

Usage:
    python esp_detector.py                   # full client area
    python esp_detector.py --conf 0.45       # confidence threshold
    python esp_detector.py --imgsz 512       # smaller input = faster
    python esp_detector.py --every 2         # infer every 2nd frame
    python esp_detector.py --show            # preview window (debug)

Shared memory layout (must match ovl.cpp):
    +0x00 int32   Seq        odd = writing
    +0x04 uint32  Magic      'YOLD' = 0x444C4F59
    +0x08 uint32  Count
    +0x0C uint32  W
    +0x10 uint32  H
    +0x14 float   InferMs
    +0x18 uint32  Pad[2]
    +0x20 DET[64] each 32 bytes:
            float x0, y0, x1, y1   screen pixels inside the captured region
            int32 cls              0 = diren (enemy), 1 = duiyou (teammate)
            float conf
            int32 pad[2]
"""

import argparse
import ctypes
import ctypes.wintypes as wt
import mmap
import struct
import sys
import time

import numpy as np
import onnxruntime as ort

try:
    import dxcam
except ImportError:
    dxcam = None

MODEL = r"E:\Users\MYX\Desktop\apex-yolo\comeoutside-nophotos apex.onnx"
SHM_NAME = "Global\\yolo_esp_v1"
SHM_MAGIC = 0x444C4F59
SHM_SIZE = 0x1000
MAX_DET = 64
CLS_NAMES = {0: "diren", 1: "duiyou"}


def dpi_aware():
    try:
        ctypes.windll.shcore.SetProcessDpiAwareness(2)
    except Exception:
        try:
            ctypes.windll.user32.SetProcessDPIAware()
        except Exception:
            pass


def find_game_rect():
    """Return the Apex client rect in desktop coordinates, or the primary
    monitor if the game is not running."""
    user32 = ctypes.windll.user32
    hwnd_found = [0]
    EnumProc = ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)

    def cb(hwnd, _):
        if not user32.IsWindowVisible(hwnd):
            return True
        n = user32.GetWindowTextLengthW(hwnd)
        if n <= 0:
            return True
        buf = ctypes.create_unicode_buffer(n + 1)
        user32.GetWindowTextW(hwnd, buf, n + 1)
        if "Apex Legends" in buf.value:
            hwnd_found[0] = hwnd
            return False
        return True

    user32.EnumWindows(EnumProc(cb), 0)
    if hwnd_found[0]:
        h = hwnd_found[0]
        r = wt.RECT()
        user32.GetClientRect(h, ctypes.byref(r))
        pt = wt.POINT(0, 0)
        user32.ClientToScreen(h, ctypes.byref(pt))
        w, hgt = r.right - r.left, r.bottom - r.top
        if w > 0 and hgt > 0:
            return pt.x, pt.y, pt.x + w, pt.y + hgt, h
    w = user32.GetSystemMetrics(0)
    h = user32.GetSystemMetrics(1)
    return 0, 0, w, h, 0


def letterbox(img, size):
    """Resize preserving aspect ratio and pad to (size, size) with gray 114."""
    h, w = img.shape[:2]
    scale = min(size / w, size / h)
    nw, nh = int(round(w * scale)), int(round(h * scale))
    import cv2
    if (nw, nh) != (w, h):
        img = cv2.resize(img, (nw, nh), interpolation=cv2.INTER_LINEAR)
    canvas = np.full((size, size, 3), 114, dtype=np.uint8)
    px, py = (size - nw) // 2, (size - nh) // 2
    canvas[py:py + nh, px:px + nw] = img
    return canvas, scale, px, py


def nms(boxes, scores, iou_thr=0.5):
    """boxes: (N,4) as x0,y0,x1,y1"""
    if len(boxes) == 0:
        return []
    x0, y0, x1, y1 = boxes[:, 0], boxes[:, 1], boxes[:, 2], boxes[:, 3]
    areas = np.maximum(0, x1 - x0) * np.maximum(0, y1 - y0)
    order = scores.argsort()[::-1]
    keep = []
    while order.size > 0:
        i = order[0]
        keep.append(int(i))
        if order.size == 1:
            break
        rest = order[1:]
        xx0 = np.maximum(x0[i], x0[rest])
        yy0 = np.maximum(y0[i], y0[rest])
        xx1 = np.minimum(x1[i], x1[rest])
        yy1 = np.minimum(y1[i], y1[rest])
        inter = np.maximum(0, xx1 - xx0) * np.maximum(0, yy1 - yy0)
        iou = inter / np.maximum(1e-9, areas[i] + areas[rest] - inter)
        order = rest[iou < iou_thr]
    return keep


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--conf", type=float, default=0.40)
    ap.add_argument("--imgsz", type=int, default=640)
    ap.add_argument("--iou", type=float, default=0.5)
    ap.add_argument("--every", type=int, default=1, help="infer every Nth frame")
    ap.add_argument("--show", action="store_true")
    args = ap.parse_args()

    dpi_aware()

    if dxcam is None:
        print("[!] dxcam not available"); return 1
    cam = dxcam.create(output_color="BGR")
    if cam is None:
        print("[!] dxcam create failed"); return 1

    so = ort.SessionOptions()
    so.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
    sess = ort.InferenceSession(MODEL, so,
                                providers=["DmlExecutionProvider",
                                           "CPUExecutionProvider"])
    in_name = sess.get_inputs()[0].name

    # warm up so the first real frame is not slow
    sess.run(None, {in_name: np.zeros((1, 3, args.imgsz, args.imgsz),
                                      dtype=np.float32)})

    shm = mmap.mmap(-1, SHM_SIZE, tagname=SHM_NAME)
    print(f"[+] shared memory {SHM_NAME} ready")
    print(f"[+] model {MODEL.split(chr(92))[-1]}")
    print(f"[+] conf={args.conf} imgsz={args.imgsz} every={args.every}")

    import cv2
    mask = shm[:4]
    frame_i = 0
    det_count = 0
    last = []
    rect = None
    rect_t = 0.0

    try:
        while True:
            now = time.perf_counter()
            if rect is None or now - rect_t > 1.0:
                rect = find_game_rect()
                rect_t = now
            l, t, r, b = rect[0], rect[1], rect[2], rect[3]
            W, H = r - l, b - t
            if W <= 0 or H <= 0:
                time.sleep(0.05); continue

            img = cam.grab(region=(l, t, r, b))
            if img is None:
                time.sleep(0.001); continue

            frame_i += 1
            if frame_i % max(1, args.every) == 0:
                t0 = time.perf_counter()
                lb, scale, px, py = letterbox(img, args.imgsz)
                blob = lb[:, :, ::-1].transpose(2, 0, 1)[None].astype(
                    np.float32) / 255.0
                out = sess.run(None, {in_name: blob})[0]
                infer_ms = (time.perf_counter() - t0) * 1000.0

                pred = out[0]                      # (6, 8400)
                pred = pred.T                      # (8400, 6)
                cls_scores = pred[:, 4:6]
                cls_id = cls_scores.argmax(1)
                conf = cls_scores.max(1)
                m = conf >= args.conf
                if m.any():
                    p = pred[m]; c = cls_id[m]; s = conf[m]
                    cx, cy, bw, bh = p[:, 0], p[:, 1], p[:, 2], p[:, 3]
                    x0 = (cx - bw / 2 - px) / scale
                    y0 = (cy - bh / 2 - py) / scale
                    x1 = (cx + bw / 2 - px) / scale
                    y1 = (cy + bh / 2 - py) / scale
                    boxes = np.stack([x0, y0, x1, y1], 1)
                    keep = []
                    for k in (0, 1):
                        idx = np.where(c == k)[0]
                        if idx.size:
                            sub = nms(boxes[idx], s[idx], args.iou)
                            keep.extend(idx[sub].tolist())
                    last = [(float(boxes[i][0]), float(boxes[i][1]),
                             float(boxes[i][2]), float(boxes[i][3]),
                             int(c[i]), float(s[i])) for i in keep]
                else:
                    last = []
                det_count = len(last)

            # publish (tear-free: Seq odd while writing)
            seq = struct.unpack_from("<i", shm, 0)[0]
            struct.pack_into("<i", shm, 0, seq + 1)
            struct.pack_into("<I", shm, 4, SHM_MAGIC)
            struct.pack_into("<II", shm, 8, min(det_count, MAX_DET), W)
            struct.pack_into("<I", shm, 16, H)
            struct.pack_into("<f", shm, 20, float(infer_ms))
            for i, d in enumerate(last[:MAX_DET]):
                struct.pack_into("<ffffif2i", shm, 0x20 + i * 32,
                                 d[0], d[1], d[2], d[3], d[4], d[5], 0, 0)
            struct.pack_into("<i", shm, 0, seq + 2)

            if args.show:
                vis = img.copy()
                for d in last:
                    col = (0, 0, 255) if d[4] == 0 else (255, 160, 0)
                    cv2.rectangle(vis, (int(d[0]), int(d[1])),
                                  (int(d[2]), int(d[3])), col, 2)
                    cv2.putText(vis, f"{CLS_NAMES[d[4]]} {d[5]:.2f}",
                                (int(d[0]), int(d[1]) - 6),
                                cv2.FONT_HERSHEY_SIMPLEX, 0.5, col, 1)
                cv2.putText(vis, f"{infer_ms:.1f}ms  {det_count} det",
                            (12, 28), cv2.FONT_HERSHEY_SIMPLEX, 0.8,
                            (0, 255, 0), 2)
                cv2.imshow("yolo esp", cv2.resize(vis, (W // 2, H // 2)))
                if cv2.waitKey(1) & 0xFF == 27:
                    break
    except KeyboardInterrupt:
        pass
    finally:
        shm.close()
        del cam
        if args.show:
            cv2.destroyAllWindows()
    return 0


if __name__ == "__main__":
    sys.exit(main())
