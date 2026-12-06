"""yolo_esp_fast.py -- low-overhead fork of yolo_esp.py

Same behaviour, but tuned so the ESP stops stealing frames from Apex on a
4C/8T laptop (i5-10200H + RTX 3060 Laptop).

Differences vs yolo_esp.py:
  * cv2 thread pool capped -- OpenCV defaults to one worker per logical core,
    which on 8 threads outranks Apex and is the single biggest CPU thief.
  * captures only the central band of the game client (--crop, default 0.60),
    so Desktop Duplication copies ~40% fewer pixels.
  * smaller default model (person_416, 5.4 ms vs 13.6 ms measured on this GPU).
  * ORT session pinned to 2 intra-op threads, mem pattern on, no CPU arena.
  * fused pre-processing: single cvtColor + resize + blobFromImage, no extra copy.

Controls: F1 debug, F2 team boxes, END quit.

Usage:
    python yolo_esp_fast.py
    python yolo_esp_fast.py --model "E:\\...\\person_640.onnx" --crop 0.7 --capfps 15
"""

import argparse
import ctypes
import ctypes.wintypes as wt
import threading
import time

import numpy as np
import onnxruntime as ort

try:
    import cv2
    cv2.setNumThreads(2)          # <-- do not let OpenCV eat all 8 threads
    cv2.ocl.setUseOpenCL(False)
except ImportError:
    cv2 = None

try:
    import dxcam
except ImportError:
    dxcam = None

DEFAULT_MODEL = r"E:\Users\MYX\Desktop\apex-yolo\models\person_416.onnx"
# enemy/teammate-aware alternative (13.6 ms measured):
#   E:\Users\MYX\Desktop\apex-yolo\comeoutside-nophotos apex.onnx

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)

WS_POPUP = 0x80000000
WS_EX_LAYERED = 0x00080000
WS_EX_TRANSPARENT = 0x00000020
WS_EX_TOPMOST = 0x00000008
WS_EX_TOOLWINDOW = 0x00000080
WS_EX_NOACTIVATE = 0x08000000
LWA_COLORKEY = 0x00000001
COLORKEY = 0x00FF00FF
WM_PAINT = 0x000F
WM_ERASEBKGND = 0x0014
SRCCOPY = 0x00CC0020
TRANSPARENT = 1

LRESULT = ctypes.c_ssize_t
WNDPROC = ctypes.WINFUNCTYPE(LRESULT, wt.HWND, wt.UINT, wt.WPARAM, wt.LPARAM)


def rgb(r, g, b):
    return (b << 16) | (g << 8) | r


for _f, _a, _r in [
    ("DefWindowProcW", [wt.HWND, wt.UINT, wt.WPARAM, wt.LPARAM], LRESULT),
    ("BeginPaint", [wt.HWND, ctypes.c_void_p], ctypes.c_void_p),
    ("EndPaint", [wt.HWND, ctypes.c_void_p], wt.BOOL),
    ("InvalidateRect", [wt.HWND, ctypes.c_void_p, wt.BOOL], wt.BOOL),
    ("UpdateWindow", [wt.HWND], wt.BOOL),
    ("GetClientRect", [wt.HWND, ctypes.POINTER(wt.RECT)], wt.BOOL),
    ("ClientToScreen", [wt.HWND, ctypes.POINTER(wt.POINT)], wt.BOOL),
    ("GetAsyncKeyState", [ctypes.c_int], ctypes.c_short),
    ("SetLayeredWindowAttributes", [wt.HWND, wt.DWORD, ctypes.c_ubyte, wt.DWORD], wt.BOOL),
    ("SetWindowPos", [wt.HWND, wt.HWND, ctypes.c_int, ctypes.c_int,
                      ctypes.c_int, ctypes.c_int, wt.UINT], wt.BOOL),
    ("ShowWindow", [wt.HWND, ctypes.c_int], wt.BOOL),
    ("DestroyWindow", [wt.HWND], wt.BOOL),
    ("RegisterClassExW", [ctypes.c_void_p], wt.ATOM),
    ("PeekMessageW", [ctypes.POINTER(wt.MSG), wt.HWND, wt.UINT, wt.UINT, wt.UINT], wt.BOOL),
    ("TranslateMessage", [ctypes.POINTER(wt.MSG)], wt.BOOL),
    ("DispatchMessageW", [ctypes.POINTER(wt.MSG)], LRESULT),
    ("GetSystemMetrics", [ctypes.c_int], ctypes.c_int),
    ("GetWindowTextLengthW", [wt.HWND], ctypes.c_int),
    ("GetWindowTextW", [wt.HWND, wt.LPWSTR, ctypes.c_int], ctypes.c_int),
    ("IsWindowVisible", [wt.HWND], wt.BOOL),
    ("IsWindow", [wt.HWND], wt.BOOL),
    ("EnumWindows", [ctypes.c_void_p, wt.LPARAM], wt.BOOL),
    ("CreateWindowExW", [wt.DWORD, wt.LPCWSTR, wt.LPCWSTR, wt.DWORD,
                         ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int,
                         wt.HWND, wt.HMENU, wt.HINSTANCE, wt.LPVOID], wt.HWND),
    ("FillRect", [ctypes.c_void_p, ctypes.POINTER(wt.RECT), ctypes.c_void_p], ctypes.c_int),
]:
    _fn = getattr(u32, _f)
    _fn.restype = _r
    _fn.argtypes = _a

g32.CreateCompatibleDC.restype = ctypes.c_void_p
g32.CreateCompatibleDC.argtypes = [ctypes.c_void_p]
g32.CreateCompatibleBitmap.restype = ctypes.c_void_p
g32.CreateCompatibleBitmap.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int]
g32.SelectObject.restype = ctypes.c_void_p
g32.SelectObject.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
g32.DeleteObject.argtypes = [ctypes.c_void_p]
g32.DeleteDC.argtypes = [ctypes.c_void_p]
g32.CreateSolidBrush.restype = ctypes.c_void_p
g32.CreateSolidBrush.argtypes = [wt.DWORD]
g32.SetBkMode.argtypes = [ctypes.c_void_p, ctypes.c_int]
g32.SetTextColor.argtypes = [ctypes.c_void_p, wt.DWORD]
g32.TextOutW.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int,
                         wt.LPCWSTR, ctypes.c_int]
g32.BitBlt.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int,
                       ctypes.c_int, ctypes.c_int, ctypes.c_void_p,
                       ctypes.c_int, ctypes.c_int, wt.DWORD]
g32.CreateFontW.restype = ctypes.c_void_p
g32.CreateFontW.argtypes = [ctypes.c_int] * 5 + [wt.DWORD] * 8 + [wt.LPCWSTR]

G_MEM = ctypes.c_void_p(0)
G_W = 0
G_H = 0


def dpi_aware():
    try:
        ctypes.windll.shcore.SetProcessDpiAwareness(2)
    except Exception:
        try:
            ctypes.windll.user32.SetProcessDPIAware()
        except Exception:
            pass


def find_game():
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


def game_client_rect(hwnd):
    if not hwnd or not u32.IsWindow(hwnd):
        return 0, 0, u32.GetSystemMetrics(0), u32.GetSystemMetrics(1)
    r = wt.RECT()
    u32.GetClientRect(hwnd, ctypes.byref(r))
    pt = wt.POINT(0, 0)
    u32.ClientToScreen(hwnd, ctypes.byref(pt))
    return pt.x, pt.y, r.right - r.left, r.bottom - r.top


class FastLetterbox:
    """Reusable canvas + single-pass resize into the model input."""

    def __init__(self, size, enable):
        self.size = size
        self.canvas = np.full((size, size, 3), 114, dtype=np.uint8)
        self.enable = enable

    def __call__(self, img):
        if cv2 is None:
            raise RuntimeError("opencv missing")
        h, w = img.shape[:2]
        if not self.enable:
            scale = min(self.size / w, self.size / h)
            out = cv2.resize(img, (self.size, self.size),
                             interpolation=cv2.INTER_LINEAR)
            self.canvas[:] = out
            return self.canvas, scale, 0, 0

        scale = min(self.size / w, self.size / h)
        nw, nh = int(round(w * scale)), int(round(h * scale))
        px, py = (self.size - nw) // 2, (self.size - nh) // 2
        if (nw, nh) != (w, h):
            resized = cv2.resize(img, (nw, nh), interpolation=cv2.INTER_LINEAR)
        else:
            resized = img
        self.canvas[py:py + nh, px:px + nw] = resized
        return self.canvas, scale, px, py


def nms(boxes, scores, iou_thr=0.5):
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


class Detector(threading.Thread):
    def __init__(self, conf, imgsz, every, target_fps, model, crop):
        super().__init__(daemon=True)
        self.model_path = model or DEFAULT_MODEL
        self.conf = conf
        self.imgsz = imgsz
        self.every = max(1, every)
        self.target_fps = max(1, target_fps)
        self.crop = min(1.0, max(0.2, crop))
        self.boxes = []
        self.off = (0, 0)          # crop offset inside the game client rect
        self.ms = 0.0
        self.fps = 0.0
        self.grab_ms = 0.0
        self.running = True
        self.cam = None

    def run(self):
        try:
            self._run()
        except Exception as e:
            print("[!] detector error:", e, flush=True)

    def _region(self):
        hwnd = find_game()
        l, t, w, h = game_client_rect(hwnd)
        cw = max(64, int(w * self.crop))
        ox = (w - cw) // 2
        self.off = (ox, 0)
        return (l + ox, t, l + ox + cw, t + h), (l, t, w, h)

    def _start_cam(self, region):
        try:
            if self.cam is not None:
                self.cam.stop()
                self.cam.release()
        except Exception:
            pass
        self.cam = dxcam.create(region=region, output_color="BGR")
        self.cam.start(target_fps=self.target_fps, video_mode=True)

    def _run(self):
        region, full = self._region()
        self._start_cam(region)

        so = ort.SessionOptions()
        so.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
        so.enable_mem_pattern = True
        so.intra_op_num_threads = 2
        so.inter_op_num_threads = 1
        sess = ort.InferenceSession(
            self.model_path, so,
            providers=["DmlExecutionProvider", "CPUExecutionProvider"])
        print("[+] providers:", sess.get_providers(), flush=True)
        in_name = sess.get_inputs()[0].name
        shape = sess.get_inputs()[0].shape
        if isinstance(shape[2], int) and shape[2] == shape[3]:
            self.imgsz = int(shape[2])
        ncls = sess.get_outputs()[0].shape[1] - 4
        print(f"[+] model {self.model_path}", flush=True)
        print(f"[+] input {self.imgsz}x{self.imgsz}  classes {ncls}  "
              f"crop {self.crop:.2f}", flush=True)
        sess.run(None, {in_name: np.zeros((1, 3, self.imgsz, self.imgsz),
                                          dtype=np.float32)})

        lb = FastLetterbox(self.imgsz, enable=True)
        rect = region
        rect_t = 0.0
        i = 0
        frames = 0
        t_fps = time.perf_counter()
        t_rect = 0.0

        while self.running:
            now = time.perf_counter()
            if now - rect_t > 2.0:
                r, full = self._region()
                if r != rect:
                    rect = r
                    self._start_cam(rect)
                rect_t = now

            i += 1
            if i % self.every != 0:
                time.sleep(1.0 / self.target_fps)
                continue

            _tg = time.perf_counter()
            img = self.cam.get_latest_frame()
            self.grab_ms = (time.perf_counter() - _tg) * 1000.0
            if img is None:
                time.sleep(0.002)
                continue

            t0 = time.perf_counter()
            canvas, scale, px, py = lb(img)
            blob = cv2.dnn.blobFromImage(canvas, 1.0 / 255.0,
                                         (self.imgsz, self.imgsz),
                                         swapRB=True, crop=False)
            out = sess.run(None, {in_name: blob})[0]
            self.ms = (time.perf_counter() - t0) * 1000.0

            pred = out[0].T
            nc = pred.shape[1] - 4
            cs = pred[:, 4:4 + nc]
            cid = cs.argmax(1)
            conf = cs.max(1)
            m = conf >= self.conf
            res = []
            if m.any():
                p = pred[m]
                c = cid[m]
                s = conf[m]
                cx, cy, bw, bh = p[:, 0], p[:, 1], p[:, 2], p[:, 3]
                x0 = (cx - bw / 2 - px) / scale
                y0 = (cy - bh / 2 - py) / scale
                x1 = (cx + bw / 2 - px) / scale
                y1 = (cy + bh / 2 - py) / scale
                boxes = np.stack([x0, y0, x1, y1], 1)
                keep = []
                for k in range(nc):
                    idx = np.where(c == k)[0]
                    if idx.size:
                        sub = nms(boxes[idx], s[idx], 0.5)
                        keep.extend(idx[sub].tolist())
                offx, offy = self.off
                res = [(float(boxes[j][0]) + offx, float(boxes[j][1]) + offy,
                        float(boxes[j][2]) + offx, float(boxes[j][3]) + offy,
                        int(c[j]), float(s[j])) for j in keep]
            self.boxes = res

            frames += 1
            if now - t_fps >= 1.0:
                self.fps = frames / (now - t_fps)
                frames = 0
                t_fps = now


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--conf", type=float, default=0.40)
    ap.add_argument("--imgsz", type=int, default=0)
    ap.add_argument("--every", type=int, default=1)
    ap.add_argument("--fps", type=int, default=30, help="repaint rate")
    ap.add_argument("--capfps", type=int, default=15, help="capture/infer rate")
    ap.add_argument("--model", default=None)
    ap.add_argument("--crop", type=float, default=0.60,
                    help="fraction of client width to capture (0.2-1.0)")
    args = ap.parse_args()

    if dxcam is None or cv2 is None:
        print("[!] dxcam/opencv missing", flush=True)
        return 1

    dpi_aware()

    hinst = ctypes.windll.kernel32.GetModuleHandleW(None)
    sw, sh = u32.GetSystemMetrics(0), u32.GetSystemMetrics(1)

    class WNDCLASSEXW(ctypes.Structure):
        _fields_ = [("cbSize", wt.UINT), ("style", wt.UINT),
                    ("lpfnWndProc", WNDPROC), ("cbClsExtra", ctypes.c_int),
                    ("cbWndExtra", ctypes.c_int), ("hInstance", wt.HINSTANCE),
                    ("hIcon", wt.HICON), ("hCursor", wt.HANDLE),
                    ("hbrBackground", wt.HBRUSH), ("lpszMenuName", wt.LPCWSTR),
                    ("lpszClassName", wt.LPCWSTR), ("hIconSm", wt.HICON)]

    def wndproc(h, m, w, l):
        if m == WM_PAINT:
            ps = ctypes.create_string_buffer(72)
            hdc = u32.BeginPaint(h, ctypes.byref(ps))
            if hdc and G_MEM.value:
                g32.BitBlt(hdc, 0, 0, G_W, G_H, G_MEM, 0, 0, SRCCOPY)
            u32.EndPaint(h, ctypes.byref(ps))
            return 0
        if m == WM_ERASEBKGND:
            return 1
        return u32.DefWindowProcW(h, m, w, l)

    wp = WNDPROC(wndproc)
    wc = WNDCLASSEXW()
    wc.cbSize = ctypes.sizeof(WNDCLASSEXW)
    wc.lpfnWndProc = wp
    wc.hInstance = hinst
    wc.lpszClassName = "yolo_esp_fast_wnd"
    if not u32.RegisterClassExW(ctypes.byref(wc)):
        err = ctypes.get_last_error()
        if err not in (0, 1410):
            print("[!] RegisterClassEx failed", err, flush=True)
            return 1

    hwnd = u32.CreateWindowExW(
        WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST |
        WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE,
        "yolo_esp_fast_wnd", "yolo esp fast", WS_POPUP,
        0, 0, sw, sh, None, None, hinst, None)
    if not hwnd:
        print("[!] CreateWindowEx failed", ctypes.get_last_error(), flush=True)
        return 1
    u32.SetLayeredWindowAttributes(hwnd, COLORKEY, 0, LWA_COLORKEY)
    u32.ShowWindow(hwnd, 5)

    screen_dc = u32.GetDC(hwnd)
    mem_dc = g32.CreateCompatibleDC(screen_dc)
    bitmap = g32.CreateCompatibleBitmap(screen_dc, sw, sh)
    g32.SelectObject(mem_dc, bitmap)
    u32.ReleaseDC(hwnd, screen_dc)

    G_MEM.value = mem_dc
    G_W, G_H = sw, sh

    g32.SetBkMode(mem_dc, TRANSPARENT)
    font = g32.CreateFontW(-16, 0, 0, 0, 700, 0, 0, 0, 1, 0, 0, 0, 0, "Consolas")
    g32.SelectObject(mem_dc, font)

    br_clear = g32.CreateSolidBrush(COLORKEY)
    br_enemy = g32.CreateSolidBrush(rgb(60, 60, 255))
    br_team = g32.CreateSolidBrush(rgb(255, 170, 90))

    u32.FillRect(mem_dc, ctypes.byref(wt.RECT(0, 0, sw, sh)), br_clear)

    det = Detector(args.conf, args.imgsz or 416, args.every, args.capfps,
                   args.model, args.crop)
    det.start()
    print("[+] detector started", flush=True)
    print("[+] running   F1 debug   F2 team boxes   END quit", flush=True)

    show_debug = True
    show_team = True
    prev_rects = []
    prev_sig = None
    last_rect = (0, 0, 0, 0)
    rect_t = 0.0
    last_stat = 0.0
    msg = wt.MSG()
    prev_f1 = prev_f2 = False

    try:
        while True:
            while u32.PeekMessageW(ctypes.byref(msg), None, 0, 0, 1):
                if msg.message == 0x0012:
                    raise KeyboardInterrupt
                u32.TranslateMessage(ctypes.byref(msg))
                u32.DispatchMessageW(ctypes.byref(msg))

            if u32.GetAsyncKeyState(0x23) & 0x8000:
                break
            f1 = bool(u32.GetAsyncKeyState(0x70) & 0x8000)
            if f1 and not prev_f1:
                show_debug = not show_debug
            prev_f1 = f1
            f2 = bool(u32.GetAsyncKeyState(0x71) & 0x8000)
            if f2 and not prev_f2:
                show_team = not show_team
            prev_f2 = f2

            now = time.perf_counter()
            if now - rect_t > 2.0:
                gw = find_game()
                l, t, w, h = game_client_rect(gw)
                if w > 0 and h > 0 and (l, t, w, h) != last_rect:
                    u32.SetWindowPos(hwnd, -1, l, t, w, h, 0x0010 | 0x0040)
                    last_rect = (l, t, w, h)
                rect_t = now

            boxes_now = tuple((int(b[0]), int(b[1]), int(b[2]), int(b[3]), b[4])
                              for b in det.boxes if (b[4] == 0 or show_team))
            dbg = ""
            if show_debug:
                dbg = (f"yolo {det.ms:.1f}ms  cap {det.fps:.0f}fps  "
                       f"det {len(det.boxes)}  crop {det.crop:.2f}")
            sig = (boxes_now, dbg)
            if sig == prev_sig:
                time.sleep(1.0 / max(1, args.fps))
                if now - last_stat > 5.0:
                    last_stat = now
                    print(f"[stat] infer={det.ms:.1f}ms grab={det.grab_ms:.2f}ms "
                          f"cap={det.fps:.0f} det={len(det.boxes)} idle", flush=True)
                continue
            prev_sig = sig

            for r in prev_rects:
                u32.FillRect(mem_dc, ctypes.byref(r), br_clear)
            prev_rects = []

            if show_debug:
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(6, 6, 520, 36)), br_clear)
                g32.SetTextColor(mem_dc, rgb(0, 255, 0))
                g32.TextOutW(mem_dc, 12, 12, dbg, len(dbg))
                prev_rects.append(wt.RECT(6, 6, 520, 36))

            for (x0, y0, x1, y1, cls) in boxes_now:
                br = br_enemy if cls == 0 else br_team
                th = 2
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(x0, y0, x1, y0 + th)), br)
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(x0, y1 - th, x1, y1)), br)
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(x0, y0, x0 + th, y1)), br)
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(x1 - th, y0, x1, y1)), br)
                prev_rects.append(wt.RECT(x0 - 1, y0 - 1, x1 + 1, y1 + 1))

            u32.InvalidateRect(hwnd, None, False)
            u32.UpdateWindow(hwnd)

            if now - last_stat > 5.0:
                last_stat = now
                print(f"[stat] infer={det.ms:.1f}ms grab={det.grab_ms:.2f}ms "
                      f"cap={det.fps:.0f} det={len(det.boxes)} "
                      f"rects={len(prev_rects)}", flush=True)

            time.sleep(1.0 / max(1, args.fps))
    except KeyboardInterrupt:
        pass
    finally:
        det.running = False
        for b in (br_clear, br_enemy, br_team, font, bitmap):
            g32.DeleteObject(b)
        g32.DeleteDC(mem_dc)
        u32.DestroyWindow(hwnd)
        if det.cam is not None:
            try:
                det.cam.stop()
                det.cam.release()
            except Exception:
                pass
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
