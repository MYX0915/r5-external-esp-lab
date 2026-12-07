"""yolo_esp.py -- pure-Python YOLO ESP, no external overlay

Lightweight alternative to the D3D11 overlay:
  * dxcam captures the Apex client area (continuous capture thread)
  * the ONNX model runs on DirectML
  * boxes are painted with GDI into a layered window whose magenta pixels
    are colour-keyed to transparent

Painting MUST happen inside WM_PAINT. Blitting into GetDC(hwnd) from outside
is ignored by DWM for layered windows and leaves the window visible as solid
black (this was observed: the whole screen went black until the process was
killed). So the render loop draws into an offscreen DIB and then calls
InvalidateRect/UpdateWindow, and the WndProc blits it during WM_PAINT.

Controls:
    F1   toggle the debug line
    F2   toggle teammate boxes
    END  quit

Usage:
    python yolo_esp.py
    python yolo_esp.py --capfps 15 --conf 0.45
"""

import argparse
import ctypes
import ctypes.wintypes as wt
import threading
import time

import numpy as np
import onnxruntime as ort

try:
    import dxcam
except ImportError:
    dxcam = None

MODEL = r"E:\Users\MYX\Desktop\apex-yolo\models\person_640.onnx"
# Alternative (8x slower, but distinguishes enemy/teammate):
#   E:\Users\MYX\Desktop\apex-yolo\comeoutside-nophotos apex.onnx

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)
k32 = ctypes.WinDLL("kernel32", use_last_error=True)

WS_POPUP = 0x80000000
WS_EX_LAYERED = 0x00080000
WS_EX_TRANSPARENT = 0x00000020
WS_EX_TOPMOST = 0x00000008
WS_EX_TOOLWINDOW = 0x00000080
WS_EX_NOACTIVATE = 0x08000000
LWA_COLORKEY = 0x00000001
COLORKEY = 0x00FF00FF                 # 0x00BBGGRR -> magenta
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
    ("BeginPaint", [wt.HWND, ctypes.c_void_p], ctypes.c_void_p),  # byref(PAINTSTRUCT)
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
g32.MoveToEx.restype = wt.BOOL
g32.MoveToEx.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int,
                         ctypes.c_void_p]
g32.LineTo.restype = wt.BOOL
g32.LineTo.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int]
g32.Ellipse.restype = wt.BOOL
g32.Ellipse.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int,
                        ctypes.c_int, ctypes.c_int]
g32.CreatePen.restype = ctypes.c_void_p
g32.CreatePen.argtypes = [ctypes.c_int, ctypes.c_int, wt.DWORD]
g32.CreateFontW.restype = ctypes.c_void_p
g32.CreateFontW.argtypes = [ctypes.c_int] * 5 + [wt.DWORD] * 8 + [wt.LPCWSTR]

# offscreen surface shared with the WndProc
class PAINTSTRUCT(ctypes.Structure):
    _fields_ = [("hdc", ctypes.c_void_p), ("fErase", wt.BOOL),
                ("rcPaint", wt.RECT), ("fRestore", wt.BOOL),
                ("fIncUpdate", wt.BOOL), ("rgbReserved", ctypes.c_ubyte * 32)]


G_MEM = ctypes.c_void_p(0)
G_WX = 0        # window origin on screen
G_WY = 0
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


_CANVAS = {}


def letterbox_blob(img, size):
    import cv2
    h, w = img.shape[:2]
    scale = min(size / w, size / h)
    nw, nh = int(round(w * scale)), int(round(h * scale))
    canvas = _CANVAS.get(size)
    if canvas is None:
        canvas = np.full((size, size, 3), 114, dtype=np.uint8)
        _CANVAS[size] = canvas
    px, py = (size - nw) // 2, (size - nh) // 2
    resized = cv2.resize(img, (nw, nh)) if (nw, nh) != (w, h) else img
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


class Detector(threading.Thread):
    def __init__(self, conf, imgsz, every, target_fps, model=None):
        super().__init__(daemon=True)
        self.model_path = model or MODEL
        self.conf = conf
        self.imgsz = imgsz
        self.every = max(1, every)
        self.target_fps = max(1, target_fps)
        self.boxes = []
        self.ms = 0.0
        self.fps = 0.0
        self.grab_ms = 0.0
        self.pre_ms = 0.0
        self.run_ms = 0.0
        self.running = True
        self.cam = None
        self.frames = 0

    def run(self):
        try:
            self._run()
        except Exception as e:
            print("[!] detector error:", e, flush=True)

    def _run(self):
        # OpenCV defaults to one worker thread per core. With the game
        # rendering and DirectML running, that thread pool thrashes and a
        # 2 ms resize turns into 100 ms. Pin it to a single thread.
        import cv2
        cv2.setNumThreads(1)

        hwnd = 0
        l, t, w, h = game_client_rect(hwnd)
        self.cam = dxcam.create(region=(l, t, l + w, t + h), output_color="BGR")
        self.cam.start(target_fps=self.target_fps, video_mode=True)

        so = ort.SessionOptions()
        so.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
        # one thread for the CPU fallback ops; the DML EP does the heavy work
        so.intra_op_num_threads = 1
        so.inter_op_num_threads = 1
        sess = ort.InferenceSession(
            self.model_path, so,
            providers=["DmlExecutionProvider", "CPUExecutionProvider"])
        print("[+] providers:", sess.get_providers(), flush=True)
        in_name = sess.get_inputs()[0].name
        _shape = sess.get_inputs()[0].shape
        if isinstance(_shape[2], int) and isinstance(_shape[3], int):
            self.imgsz = int(_shape[2]) if _shape[2] == _shape[3] else self.imgsz
        print(f"[+] input {self.imgsz}x{self.imgsz}  classes {sess.get_outputs()[0].shape[1]-4}", flush=True)
        sess.run(None, {in_name: np.zeros((1, 3, self.imgsz, self.imgsz),
                                          dtype=np.float32)})

        rect = (l, t, l + w, t + h)
        rect_t = 0.0
        i = 0
        frames = 0
        t_fps = time.perf_counter()

        while self.running:
            now = time.perf_counter()
            if now - rect_t > 2.0:
                if not hwnd or not u32.IsWindow(hwnd):
                    hwnd = find_game()
                nl, nt, nw, nh = game_client_rect(hwnd)
                nr = (nl, nt, nl + nw, nt + nh)
                if nr != rect and nw > 0 and nh > 0:
                    rect = nr
                    try:
                        self.cam.stop()
                    except Exception:
                        pass
                    self.cam.release()
                    self.cam = dxcam.create(region=rect, output_color="BGR")
                    self.cam.start(target_fps=self.target_fps, video_mode=True)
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
            blob, scale, px, py = letterbox_blob(img, self.imgsz)
            t1 = time.perf_counter()
            out = sess.run(None, {in_name: blob})[0]
            self.ms = (time.perf_counter() - t0) * 1000.0
            self.pre_ms = (t1 - t0) * 1000.0
            self.run_ms = (time.perf_counter() - t1) * 1000.0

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
                res = [(float(boxes[j][0]), float(boxes[j][1]),
                        float(boxes[j][2]), float(boxes[j][3]),
                        int(c[j]), float(s[j])) for j in keep]
            self.boxes = res

            frames += 1
            if now - t_fps >= 1.0:
                self.fps = frames / (now - t_fps)
                frames = 0
                t_fps = now


# Proportional skeleton: positions are fractions of the detection box.
# These are the only joints we need; a real animated skeleton would come from
# the model bone matrices, which are not reachable here (see the project log,
# section 223).
JOINTS = {
    "head":   (0.50, 0.06),
    "neck":   (0.50, 0.14),
    "chest":  (0.50, 0.30),
    "pelvis": (0.50, 0.52),
    "l_sho":  (0.32, 0.26),
    "r_sho":  (0.68, 0.26),
    "l_elb":  (0.26, 0.40),
    "r_elb":  (0.74, 0.40),
    "l_hand": (0.24, 0.52),
    "r_hand": (0.76, 0.52),
    "l_hip":  (0.38, 0.54),
    "r_hip":  (0.62, 0.54),
    "l_knee": (0.37, 0.76),
    "r_knee": (0.63, 0.76),
    "l_foot": (0.36, 0.98),
    "r_foot": (0.64, 0.98),
}

LINKS = {
    1: [("head", "neck"), ("neck", "chest"), ("chest", "pelvis")],
    2: [("neck", "l_sho"), ("l_sho", "l_elb"), ("l_elb", "l_hand"),
        ("neck", "r_sho"), ("r_sho", "r_elb"), ("r_elb", "r_hand")],
    3: [("pelvis", "l_hip"), ("l_hip", "l_knee"), ("l_knee", "l_foot"),
        ("pelvis", "r_hip"), ("r_hip", "r_knee"), ("r_knee", "r_foot")],
}


def draw_skeleton(dc, x0, y0, x1, y1, stage):
    """Draw a stick figure scaled into the detection box."""
    w = x1 - x0
    h = y1 - y0
    if w < 6 or h < 12:
        return
    pts = {k: (int(x0 + fx * w), int(y0 + fy * h))
           for k, (fx, fy) in JOINTS.items()}
    links = list(LINKS[1])
    if stage >= 2:
        links += LINKS[2]
    if stage >= 3:
        links += LINKS[3]
    for a, b in links:
        pa, pb = pts[a], pts[b]
        g32.MoveToEx(dc, pa[0], pa[1], None)
        g32.LineTo(dc, pb[0], pb[1])
    # head marker, useful when verifying the alignment
    hx, hy = pts["head"]
    g32.Ellipse(dc, hx - 3, hy - 3, hx + 4, hy + 4)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--conf", type=float, default=0.40)
    ap.add_argument("--imgsz", type=int, default=0, help="0 = read from model")
    ap.add_argument("--every", type=int, default=1)
    ap.add_argument("--fps", type=int, default=30, help="repaint rate")
    ap.add_argument("--capfps", type=int, default=15, help="capture/infer rate")
    ap.add_argument("--model", default=None, help="override onnx path")
    ap.add_argument("--all-enemy", action="store_true",
                    help="draw every detection red, ignore the class")
    ap.add_argument("--skeleton", type=int, default=0, metavar="N",
                    help="draw a proportional skeleton inside each box: "
                         "1=spine only, 2=+arms, 3=+legs")
    args = ap.parse_args()

    if dxcam is None:
        print("[!] dxcam missing", flush=True)
        return 1

    # The game saturates every core, so this process gets starved and a 3 ms
    # resize took 30-45 ms. Raising the priority keeps the detector responsive.
    try:
        k32.SetPriorityClass(k32.GetCurrentProcess(), 0x0080)  # HIGH
        print("[+] process priority: HIGH", flush=True)
    except Exception as e:
        print("[!] priority:", e, flush=True)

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
            ps = PAINTSTRUCT()
            hdc = u32.BeginPaint(h, ctypes.byref(ps))
            if hdc and G_MEM.value:
                # only the invalidated region: a full 1920x1080 blit through
                # DWM on every detection change was starving the model.
                r = ps.rcPaint
                dx = r.right - r.left
                dy = r.bottom - r.top
                if dx > 0 and dy > 0:
                    g32.BitBlt(hdc, r.left, r.top, dx, dy, G_MEM,
                               r.left + G_WX, r.top + G_WY, SRCCOPY)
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
    wc.lpszClassName = "yolo_esp_wnd"
    if not u32.RegisterClassExW(ctypes.byref(wc)):
        err = ctypes.get_last_error()
        if err not in (0, 1410):        # 1410 = class already exists
            print("[!] RegisterClassEx failed", err, flush=True)
            return 1

    hwnd = u32.CreateWindowExW(
        WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST |
        WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE,
        "yolo_esp_wnd", "yolo esp", WS_POPUP,
        0, 0, sw, sh, None, None, hinst, None)
    if not hwnd:
        print("[!] CreateWindowEx failed", ctypes.get_last_error(), flush=True)
        return 1
    u32.SetLayeredWindowAttributes(hwnd, COLORKEY, 0, LWA_COLORKEY)
    u32.ShowWindow(hwnd, 0)      # hidden until there is something to draw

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

    pen_enemy = g32.CreatePen(0, 2, rgb(255, 60, 60))
    pen_team = g32.CreatePen(0, 2, rgb(90, 170, 255))
    br_clear = g32.CreateSolidBrush(COLORKEY)
    br_enemy = g32.CreateSolidBrush(rgb(255, 60, 60))    # red
    br_team = g32.CreateSolidBrush(rgb(90, 170, 255))    # blue

    # whole surface starts as the colour key so the window is fully transparent
    u32.FillRect = getattr(u32, "FillRect")
    u32.FillRect.restype = ctypes.c_int
    u32.FillRect.argtypes = [ctypes.c_void_p, ctypes.POINTER(wt.RECT),
                             ctypes.c_void_p]
    u32.FillRect(mem_dc, ctypes.byref(wt.RECT(0, 0, sw, sh)), br_clear)

    det = Detector(args.conf, args.imgsz or 640, args.every, args.capfps, args.model)
    det.start()
    print("[+] detector started", flush=True)
    print("[+] running   F1 debug   F2 team boxes   END quit", flush=True)

    show_debug = True
    show_team = True
    prev_rects = []
    prev_sig = None
    prev_dbg = ""
    win_rect = [None]
    win_shown = [False]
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

            boxes_now = tuple((int(b[0]), int(b[1]), int(b[2]), int(b[3]),
                               0 if args.all_enemy else b[4])
                              for b in det.boxes
                              if args.all_enemy or b[4] == 0 or show_team)
            dbg = ""
            if show_debug:
                dbg = (f"yolo {det.ms:.1f}ms  cap {det.fps:.0f}fps  "
                       f"det {len(det.boxes)}")
            sig = (boxes_now, dbg)
            if sig == prev_sig:
                time.sleep(1.0 / max(1, args.fps))
                if now - last_stat > 3.0:
                    last_stat = now
                    print(f"[stat] infer={det.ms:.1f}ms pre={det.pre_ms:.1f} "
                          f"run={det.run_ms:.1f} grab={det.grab_ms:.1f} "
                          f"capfps={det.fps:.0f} det={len(det.boxes)}",
                          flush=True)
                continue
            prev_sig = sig

            for r in prev_rects:
                u32.FillRect(mem_dc, ctypes.byref(r), br_clear)
            prev_rects = []

            if show_debug:
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(6, 6, 460, 36)), br_clear)
                g32.SetTextColor(mem_dc, rgb(0, 255, 0))
                g32.TextOutW(mem_dc, 12, 12, dbg, len(dbg))
                prev_rects.append(wt.RECT(6, 6, 460, 36))

            for (x0, y0, x1, y1, cls) in boxes_now:
                br = br_enemy if cls == 0 else br_team
                th = 2
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(x0, y0, x1, y0 + th)), br)
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(x0, y1 - th, x1, y1)), br)
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(x0, y0, x0 + th, y1)), br)
                u32.FillRect(mem_dc, ctypes.byref(wt.RECT(x1 - th, y0, x1, y1)), br)
                if args.skeleton > 0:
                    old = g32.SelectObject(
                        mem_dc, pen_enemy if cls == 0 else pen_team)
                    g32.SetBkMode(mem_dc, TRANSPARENT)
                    draw_skeleton(mem_dc, x0, y0, x1, y1, args.skeleton)
                    g32.SelectObject(mem_dc, old)
                prev_rects.append(wt.RECT(x0 - 1, y0 - 1, x1 + 1, y1 + 1))

            # Size the window to the boxes' bounding box. A full-screen
            # layered window makes DWM composite 1920x1080 every frame, which
            # was costing more than the capture and the model together.
            if prev_rects:
                ux0 = min(r.left for r in prev_rects) - 8
                uy0 = min(r.top for r in prev_rects) - 8
                ux1 = max(r.right for r in prev_rects) + 8
                uy1 = max(r.bottom for r in prev_rects) + 8
                ux0 = max(0, ux0); uy0 = max(0, uy0)
                ux1 = min(G_W, ux1); uy1 = min(G_H, uy1)
                if ux1 - ux0 > 0 and uy1 - uy0 > 0:
                    if (ux0, uy0, ux1 - ux0, uy1 - uy0) != win_rect[0]:
                        u32.SetWindowPos(hwnd, -1, ux0, uy0,
                                         ux1 - ux0, uy1 - uy0, 0x0010 | 0x0040)
                        win_rect[0] = (ux0, uy0, ux1 - ux0, uy1 - uy0)
                        G_WX, G_WY = ux0, uy0
                    u32.InvalidateRect(hwnd, None, False)
                    u32.UpdateWindow(hwnd)
                    if not win_shown[0]:
                        u32.ShowWindow(hwnd, 4)
                        win_shown[0] = True
            elif win_shown[0]:
                u32.ShowWindow(hwnd, 0)
                win_shown[0] = False

            if now - last_stat > 3.0:
                last_stat = now
                print(f"[stat] infer={det.ms:.1f}ms pre={det.pre_ms:.1f} "
                      f"run={det.run_ms:.1f} grab={det.grab_ms:.1f} "
                      f"capfps={det.fps:.0f} det={len(det.boxes)} "
                      f"rects={len(prev_rects)}", flush=True)

            time.sleep(1.0 / max(1, args.fps))
    except KeyboardInterrupt:
        pass
    finally:
        det.running = False
        for b in (br_clear, br_enemy, br_team, font, bitmap,
                  pen_enemy, pen_team):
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
