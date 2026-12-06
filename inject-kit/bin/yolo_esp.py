"""yolo_esp.py -- pure-Python YOLO ESP, no external overlay

Lightweight alternative to the D3D11 overlay:
  * dxcam captures the Apex client area (GPU readback, ~0.6 ms)
  * the ONNX model runs on DirectML (~9 ms/frame)
  * boxes are drawn by GDI into a layered window whose magenta pixels are
    colour-keyed to transparent

No D3D11, no ImGui, no shared memory, no second process.

Controls:
    F1   toggle the debug line
    F2   toggle teammate boxes
    END  quit

Usage:
    python yolo_esp.py
    python yolo_esp.py --conf 0.45 --imgsz 640 --every 1 --fps 60
"""

import argparse
import ctypes
import ctypes.wintypes as wt
import time

import numpy as np
import onnxruntime as ort

try:
    import dxcam
except ImportError:
    dxcam = None

MODEL = r"E:\Users\MYX\Desktop\apex-yolo\comeoutside-nophotos apex.onnx"

# ---------------- GDI / user32 ----------------
u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)

WS_POPUP = 0x80000000
WS_EX_LAYERED = 0x00080000
WS_EX_TRANSPARENT = 0x00000020
WS_EX_TOPMOST = 0x00000008
WS_EX_TOOLWINDOW = 0x00000080
WS_EX_NOACTIVATE = 0x08000000
LWA_COLORKEY = 0x00000001
COLORKEY = 0x00FF00FF           # 0x00BBGGRR -> magenta

WNDPROC = ctypes.WINFUNCTYPE(ctypes.c_ssize_t, wt.HWND, wt.UINT,
                             wt.WPARAM, wt.LPARAM)

LRESULT = ctypes.c_ssize_t
HBRUSH = ctypes.c_void_p
HDC = ctypes.c_void_p
HPEN = ctypes.c_void_p
HFONT = ctypes.c_void_p

u32.DefWindowProcW.restype = LRESULT
u32.DefWindowProcW.argtypes = [wt.HWND, wt.UINT, wt.WPARAM, wt.LPARAM]
u32.CreateWindowExW.restype = wt.HWND
u32.CreateWindowExW.argtypes = [wt.DWORD, wt.LPCWSTR, wt.LPCWSTR, wt.DWORD,
                                ctypes.c_int, ctypes.c_int, ctypes.c_int,
                                ctypes.c_int, wt.HWND, wt.HMENU, wt.HINSTANCE,
                                wt.LPVOID]
u32.SetLayeredWindowAttributes.argtypes = [wt.HWND, wt.DWORD, ctypes.c_ubyte,
                                           wt.DWORD]
u32.GetClientRect.argtypes = [wt.HWND, ctypes.POINTER(wt.RECT)]
u32.ClientToScreen.argtypes = [wt.HWND, ctypes.POINTER(wt.POINT)]
u32.GetAsyncKeyState.restype = ctypes.c_short
u32.GetDC.restype = HDC
u32.GetDC.argtypes = [wt.HWND]
u32.ReleaseDC.argtypes = [wt.HWND, HDC]
u32.SetWindowPos.argtypes = [wt.HWND, wt.HWND, ctypes.c_int, ctypes.c_int,
                             ctypes.c_int, ctypes.c_int, wt.UINT]
u32.ShowWindow.argtypes = [wt.HWND, ctypes.c_int]
u32.UpdateWindow.argtypes = [wt.HWND]

g32.CreateCompatibleDC.restype = HDC
g32.CreateCompatibleDC.argtypes = [HDC]
g32.CreateCompatibleBitmap.restype = ctypes.c_void_p
g32.CreateCompatibleBitmap.argtypes = [HDC, ctypes.c_int, ctypes.c_int]
g32.SelectObject.restype = ctypes.c_void_p
g32.SelectObject.argtypes = [HDC, ctypes.c_void_p]
g32.DeleteObject.argtypes = [ctypes.c_void_p]
g32.DeleteDC.argtypes = [HDC]
g32.CreateSolidBrush.restype = HBRUSH
g32.CreateSolidBrush.argtypes = [wt.DWORD]
u32.FillRect.restype = ctypes.c_int
u32.FillRect.argtypes = [HDC, ctypes.POINTER(wt.RECT), HBRUSH]
g32.BitBlt.argtypes = [HDC, ctypes.c_int, ctypes.c_int, ctypes.c_int,
                       ctypes.c_int, HDC, ctypes.c_int, ctypes.c_int, wt.DWORD]
g32.SetBkMode.argtypes = [HDC, ctypes.c_int]
g32.SetTextColor.argtypes = [HDC, wt.DWORD]
g32.TextOutW.argtypes = [HDC, ctypes.c_int, ctypes.c_int, wt.LPCWSTR,
                         ctypes.c_int]
g32.CreateFontW.restype = HFONT
g32.CreateFontW.argtypes = [ctypes.c_int] * 5 + [wt.DWORD] * 8 + [wt.LPCWSTR]


u32.RegisterClassExW.restype = wt.ATOM
u32.RegisterClassExW.argtypes = [ctypes.c_void_p]
u32.PeekMessageW.restype = wt.BOOL
u32.PeekMessageW.argtypes = [ctypes.POINTER(wt.MSG), wt.HWND, wt.UINT, wt.UINT, wt.UINT]
u32.TranslateMessage.argtypes = [ctypes.POINTER(wt.MSG)]
u32.DispatchMessageW.restype = LRESULT
u32.DispatchMessageW.argtypes = [ctypes.POINTER(wt.MSG)]
u32.DestroyWindow.argtypes = [wt.HWND]
u32.GetSystemMetrics.argtypes = [ctypes.c_int]
u32.GetWindowTextLengthW.argtypes = [wt.HWND]
u32.GetWindowTextW.argtypes = [wt.HWND, wt.LPWSTR, ctypes.c_int]
u32.IsWindowVisible.argtypes = [wt.HWND]
u32.EnumWindows.argtypes = [ctypes.c_void_p, wt.LPARAM]

SRCCOPY = 0x00CC0020
TRANSPARENT = 1


def rgb(r, g, b):
    return (b << 16) | (g << 8) | r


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
    EnumProc = ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)

    def cb(hwnd, _):
        if not u32.IsWindowVisible(hwnd):
            return True
        n = u32.GetWindowTextLengthW(hwnd)
        if n <= 0:
            return True
        buf = ctypes.create_unicode_buffer(n + 1)
        u32.GetWindowTextW(hwnd, buf, n + 1)
        if "Apex Legends" in buf.value:
            found[0] = hwnd
            return False
        return True

    u32.EnumWindows(EnumProc(cb), 0)
    return found[0]


def game_client_rect(hwnd):
    if not hwnd:
        return 0, 0, u32.GetSystemMetrics(0), u32.GetSystemMetrics(1)
    r = wt.RECT()
    u32.GetClientRect(hwnd, ctypes.byref(r))
    pt = wt.POINT(0, 0)
    u32.ClientToScreen(hwnd, ctypes.byref(pt))
    return pt.x, pt.y, r.right - r.left, r.bottom - r.top


# ---------------- detection helpers ----------------
_CANVAS = {}


def letterbox_blob(img, size):
    """Letterbox into a cached canvas and build the NCHW float blob in one pass.

    Using a preallocated canvas plus cv2.dnn.blobFromImage avoids the three
    separate array copies of the naive path (BGR->RGB, HWC->CHW, uint8->float)
    and, importantly, hands onnxruntime a contiguous buffer. Measured:
    naive pre 10.5 ms + infer 13.9 ms  vs  blob pre 8.2 ms + infer 8.3 ms.
    """
    import cv2
    h, w = img.shape[:2]
    scale = min(size / w, size / h)
    nw, nh = int(round(w * scale)), int(round(h * scale))
    canvas = _CANVAS.get(size)
    if canvas is None:
        canvas = np.full((size, size, 3), 114, dtype=np.uint8)
        _CANVAS[size] = canvas
    px, py = (size - nw) // 2, (size - nh) // 2
    if (nw, nh) != (w, h):
        resized = cv2.resize(img, (nw, nh), interpolation=cv2.INTER_LINEAR)
    else:
        resized = img
    canvas[py:py + nh, px:px + nw] = resized
    blob = cv2.dnn.blobFromImage(canvas, 1.0 / 255.0, (size, size),
                                 swapRB=True, crop=False)
    return blob, scale, px, py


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


class Detector:
    """Runs capture + inference on a background thread."""

    def __init__(self, conf, imgsz, every, target_fps=60):
        self.conf = conf
        self.imgsz = imgsz
        self.every = max(1, every)
        self.target_fps = max(1, target_fps)
        self.boxes = []
        self.ms = 0.0
        self.fps = 0.0
        self.running = True
        self.cam = None
        self.sess = None

    def start(self):
        import threading
        self.thread = threading.Thread(target=self._run, daemon=True)
        self.thread.start()

    def _run(self):
        if getattr(self, 'disabled', False):
            while self.running:
                time.sleep(0.2)
            return
        import cv2  # noqa: F401
        _hwnd0 = find_game()
        _l, _t, _w, _h = game_client_rect(_hwnd0)
        self.cam = dxcam.create(region=(_l, _t, _l + _w, _t + _h),
                                output_color="BGR")
        self.cam.start(target_fps=self.target_fps, video_mode=True)
        so = ort.SessionOptions()
        so.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
        self.sess = ort.InferenceSession(
            MODEL, so, providers=["DmlExecutionProvider", "CPUExecutionProvider"])
        print("[+] providers:", self.sess.get_providers(), flush=True)
        self.in_name = self.sess.get_inputs()[0].name
        self.sess.run(None, {self.in_name: np.zeros(
            (1, 3, self.imgsz, self.imgsz), dtype=np.float32)})

        hwnd = 0
        rect_t = 0.0
        rect = (0, 0, 0, 0)
        frames = 0
        t_fps = time.perf_counter()
        i = 0

        while self.running:
            now = time.perf_counter()
            if now - rect_t > 2.0 or not hwnd:
                if not hwnd or not u32.IsWindow(hwnd):
                    hwnd = find_game() or hwnd
                l, t, w, h = game_client_rect(hwnd)
                rect = (l, t, l + w, t + h)
                rect_t = now
            l, t, r, b = rect
            if r - l <= 0 or b - t <= 0:
                time.sleep(0.05)
                continue
            _ = (l, t)

            i += 1
            if i % self.every != 0:
                # do not capture frames we are not going to infer
                time.sleep(1.0 / max(1, self.target_fps))
                continue

            _tg = time.perf_counter()
            img = self.cam.get_latest_frame()
            self.grab_ms = (time.perf_counter() - _tg) * 1000.0
            if img is None:
                # no new frame yet: yield instead of spinning
                time.sleep(0.001)
                continue

            if True:
                t0 = time.perf_counter()
                blob, scale, px, py = letterbox_blob(img, self.imgsz)
                out = self.sess.run(None, {self.in_name: blob})[0]
                self.ms = (time.perf_counter() - t0) * 1000.0

                pred = out[0].T
                cs = pred[:, 4:6]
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
                    for k in (0, 1):
                        idx = np.where(c == k)[0]
                        if idx.size:
                            sub = nms(boxes[idx], s[idx], 0.5)
                            keep.extend(idx[sub].tolist())
                    res = [(float(boxes[j][0]), float(boxes[j][1]),
                            float(boxes[j][2]), float(boxes[j][3]),
                            int(c[j]), float(s[j])) for j in keep]
                self.boxes = res

            frames += 1
            self.n_frames = frames
            if now - t_fps >= 1.0:
                self.fps = frames / (now - t_fps)
                frames = 0
                t_fps = now


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--conf", type=float, default=0.40)
    ap.add_argument("--imgsz", type=int, default=640)
    ap.add_argument("--every", type=int, default=1)
    ap.add_argument("--fps", type=int, default=20, help="draw rate")
    ap.add_argument("--capfps", type=int, default=10, help="capture/infer rate")
    args = ap.parse_args()

    if dxcam is None:
        print("[!] dxcam missing")
        return 1

    dpi_aware()

    det = Detector(args.conf, args.imgsz, args.every, args.capfps)
    det.disabled = (args.capfps <= 0)
    det.start()
    print("[+] detector started")

    hinst = ctypes.windll.kernel32.GetModuleHandleW(None)
    WNDCLASS = type("WNDCLASSW", (ctypes.Structure,), {})
    # use the real WNDCLASSW layout
    class WNDCLASSEXW(ctypes.Structure):
        _fields_ = [("cbSize", wt.UINT), ("style", wt.UINT),
                    ("lpfnWndProc", WNDPROC), ("cbClsExtra", ctypes.c_int),
                    ("cbWndExtra", ctypes.c_int), ("hInstance", wt.HINSTANCE),
                    ("hIcon", wt.HICON), ("hCursor", wt.HANDLE),
                    ("hbrBackground", wt.HBRUSH), ("lpszMenuName", wt.LPCWSTR),
                    ("lpszClassName", wt.LPCWSTR), ("hIconSm", wt.HICON)]

    msg = wt.MSG()
    wndproc = WNDPROC(lambda h, m, w, l: u32.DefWindowProcW(h, m, w, l))

    wc = WNDCLASSEXW()
    wc.cbSize = ctypes.sizeof(WNDCLASSEXW)
    wc.lpfnWndProc = wndproc
    wc.hInstance = hinst
    wc.lpszClassName = "yolo_esp_wnd"
    u32.RegisterClassExW(ctypes.byref(wc))

    sw, sh = u32.GetSystemMetrics(0), u32.GetSystemMetrics(1)
    hwnd = u32.CreateWindowExW(
        WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST |
        WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE,
        "yolo_esp_wnd", "yolo esp", WS_POPUP,
        0, 0, sw, sh, None, None, hinst, None)
    if not hwnd:
        print("[!] CreateWindowEx failed", ctypes.get_last_error())
        return 1
    u32.SetLayeredWindowAttributes(hwnd, COLORKEY, 0, LWA_COLORKEY)
    u32.ShowWindow(hwnd, 5)
    u32.UpdateWindow(hwnd)

    scr_dc = u32.GetDC(hwnd)
    mem_dc = g32.CreateCompatibleDC(scr_dc)
    bitmap = g32.CreateCompatibleBitmap(scr_dc, sw, sh)
    g32.SelectObject(mem_dc, bitmap)
    g32.SetBkMode(mem_dc, TRANSPARENT)
    font = g32.CreateFontW(-16, 0, 0, 0, 700, 0, 0, 0, 1, 0, 0, 0, 0, "Consolas")
    g32.SelectObject(mem_dc, font)

    br_clear = g32.CreateSolidBrush(COLORKEY)
    br_enemy = g32.CreateSolidBrush(rgb(60, 60, 255))
    br_team = g32.CreateSolidBrush(rgb(255, 170, 90))
    br_black = g32.CreateSolidBrush(rgb(0, 0, 0))

    show_debug = True
    show_team = True
    prev_rects = []
    prev_debug = None
    cached = [find_game()]
    last_rect = (0, 0, 0, 0)
    rect_t = 0.0

    print("[+] running   F1 debug   F2 team boxes   END quit")

    try:
        prev_f1 = prev_f2 = False
        last = time.perf_counter()
        while True:
            while u32.PeekMessageW(ctypes.byref(msg), None, 0, 0, 1):
                if msg.message == 0x0012:      # WM_QUIT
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

            # follow the game window
            now = time.perf_counter()
            if now - rect_t > 2.0:
                gw = cached[0]
                if not gw or not u32.IsWindow(gw):
                    gw = find_game()
                    cached[0] = gw
                if gw:
                    l, t, w, h = game_client_rect(gw)
                    if (l, t, w, h) != last_rect:
                        u32.SetWindowPos(hwnd, -1, l, t, w, h, 0x0010 | 0x0040)
                        last_rect = (l, t, w, h)
                rect_t = now

            boxes_now = tuple((int(b[0]), int(b[1]), int(b[2]), int(b[3]),
                               b[4]) for b in det.boxes
                              if (b[4] == 0 or show_team))
            changed = (boxes_now != getattr(main, "_prev_boxes", None)
                       or show_debug != getattr(main, "_prev_dbg_on", None))
            main._prev_boxes = boxes_now
            main._prev_dbg_on = show_debug

            # clear only the previous boxes (full-screen clear is far too costly)
            for r in prev_rects:
                u32.FillRect(mem_dc, ctypes.byref(r), br_clear)
            prev_rects = []

            if not changed:
                # nothing to redraw; just yield
                time.sleep(1.0 / max(1, args.fps))
                last = time.perf_counter()
                continue

            for (x0, y0, x1, y1, cls, conf) in list(det.boxes):
                if cls == 1 and not show_team:
                    continue
                br = br_enemy if cls == 0 else br_team
                x0, y0, x1, y1 = int(x0), int(y0), int(x1), int(y1)
                t = 2
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(x0, y0, x1, y0 + t)), br)
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(x0, y1 - t, x1, y1)), br)
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(x0, y0, x0 + t, y1)), br)
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(x1 - t, y0, x1, y1)), br)
                label = ("diren" if cls == 0 else "duiyou") + f" {conf:.2f}"
                g32.SetTextColor(mem_dc, rgb(60, 60, 255) if cls == 0 else rgb(255, 170, 90))
                g32.TextOutW(mem_dc, x0, y0 - 18, label, len(label))
                # remember the area we painted so the next frame can erase it
                prev_rects.append(wt.RECT(x0 - 2, y0 - 22, x1 + 2, y1 + 2))

            if show_debug:
                line = f"yolo {det.ms:.1f}ms  cap {det.fps:.0f}fps  det {len(det.boxes)}"
                if line != prev_debug:
                    u32.FillRect(mem_dc, ctypes.byref(
                        wt.RECT(6, 6, 420, 34)), br_clear)
                    g32.SetTextColor(mem_dc, rgb(0, 255, 0))
                    g32.TextOutW(mem_dc, 12, 12, line, len(line))
                    prev_debug = line

            _td = time.perf_counter()
            if changed:
                # blit only the dirty region (all box rects union debug line)
                bx0 = by0 = 10 ** 9
                bx1 = by1 = -10 ** 9
                for r in prev_rects:
                    bx0 = min(bx0, r.left); by0 = min(by0, r.top)
                    bx1 = max(bx1, r.right); by1 = max(by1, r.bottom)
                if show_debug:
                    bx0 = min(bx0, 0); by0 = min(by0, 0)
                    bx1 = max(bx1, 440); by1 = max(by1, 40)
                if bx1 > bx0 and by1 > by0:
                    bx0 = max(0, bx0); by0 = max(0, by0)
                    bx1 = min(sw, bx1); by1 = min(sh, by1)
                    g32.BitBlt(scr_dc, bx0, by0, bx1 - bx0, by1 - by0,
                               mem_dc, bx0, by0, SRCCOPY)
            draw_ms = (time.perf_counter() - _td) * 1000.0
            draw_acc = getattr(main, "_da", 0.0) + draw_ms
            main._da = draw_acc
            if now - getattr(main, "_lt", 0) > 2.0:
                main._lt = now
                print(f"[stat] draw={getattr(main,'_da',0):.1f}ms/2s "
                      f"grab={getattr(det,'grab_ms',0):.1f}ms "
                      f"infer={det.ms:.1f}ms capfps={det.fps:.0f} "
                      f"det={len(det.boxes)}", flush=True)
                main._da = 0.0

            # frame limiter
            dt = 1.0 / max(1, args.fps)
            el = time.perf_counter() - last
            if el < dt:
                time.sleep(dt - el)
            last = time.perf_counter()
    except KeyboardInterrupt:
        pass
    finally:
        det.running = False
        g32.DeleteObject(br_clear)
        g32.DeleteObject(br_enemy)
        g32.DeleteObject(br_team)
        g32.DeleteObject(br_black)
        g32.DeleteObject(font)
        g32.DeleteObject(bitmap)
        g32.DeleteDC(mem_dc)
        u32.ReleaseDC(hwnd, scr_dc)
        u32.DestroyWindow(hwnd)
        del det.cam
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
