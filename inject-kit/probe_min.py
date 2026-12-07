"""probe_min.py -- minimal topmost window with full diagnostics.

Prints the handle, last error, rect, visibility, and then captures the screen
while the window is alive, reporting the pixel count of its fill colour.
"""

import ctypes
import ctypes.wintypes as wt
import time

import numpy as np

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)
k32 = ctypes.WinDLL("kernel32", use_last_error=True)

k32.GetModuleHandleW.restype = wt.HMODULE
k32.GetModuleHandleW.argtypes = [wt.LPCWSTR]
u32.CreateWindowExW.restype = wt.HWND
u32.CreateWindowExW.argtypes = [wt.DWORD, wt.LPCWSTR, wt.LPCWSTR, wt.DWORD,
                                ctypes.c_int, ctypes.c_int, ctypes.c_int,
                                ctypes.c_int, wt.HWND, wt.HMENU, wt.HINSTANCE,
                                ctypes.c_void_p]
u32.RegisterClassExW.restype = wt.ATOM
u32.GetWindowRect.argtypes = [wt.HWND, ctypes.POINTER(wt.RECT)]
u32.IsWindowVisible.argtypes = [wt.HWND]
u32.ShowWindow.argtypes = [wt.HWND, ctypes.c_int]
u32.FillRect.argtypes = [wt.HDC, ctypes.c_void_p, ctypes.c_void_p]
u32.BeginPaint.restype = wt.HDC
u32.BeginPaint.argtypes = [wt.HWND, ctypes.c_void_p]
u32.EndPaint.argtypes = [wt.HWND, ctypes.c_void_p]
u32.InvalidateRect.argtypes = [wt.HWND, ctypes.c_void_p, wt.BOOL]
u32.PeekMessageW.argtypes = [ctypes.POINTER(wt.MSG), wt.HWND, ctypes.c_uint,
                             ctypes.c_uint, ctypes.c_uint]
u32.TranslateMessage.argtypes = [ctypes.POINTER(wt.MSG)]
u32.DispatchMessageW.argtypes = [ctypes.POINTER(wt.MSG)]
u32.DefWindowProcW.restype = ctypes.c_ssize_t
u32.DefWindowProcW.argtypes = [wt.HWND, ctypes.c_uint, ctypes.c_uint,
                               ctypes.c_ssize_t]
g32.CreateSolidBrush.restype = ctypes.c_void_p
g32.CreateSolidBrush.argtypes = [wt.DWORD]
g32.CreateCompatibleDC.restype = wt.HDC
g32.CreateCompatibleDC.argtypes = [wt.HDC]
g32.CreateCompatibleBitmap.restype = wt.HBITMAP
g32.CreateCompatibleBitmap.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int]
g32.SelectObject.restype = wt.HGDIOBJ
g32.SelectObject.argtypes = [wt.HDC, wt.HGDIOBJ]
g32.BitBlt.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int, ctypes.c_int,
                       ctypes.c_int, wt.HDC, ctypes.c_int, ctypes.c_int,
                       wt.DWORD]
g32.GetDIBits.argtypes = [wt.HDC, wt.HBITMAP, ctypes.c_uint, ctypes.c_uint,
                          ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
u32.GetDC.restype = wt.HDC
u32.GetDC.argtypes = [wt.HWND]

WNDPROC = ctypes.WINFUNCTYPE(ctypes.c_ssize_t, wt.HWND, ctypes.c_uint,
                             ctypes.c_uint, ctypes.c_ssize_t)
WM_PAINT = 0x000F
WS_EX_TOPMOST = 0x00000008
WS_EX_TOOLWINDOW = 0x00000080
WS_POPUP = 0x80000000
BRUSH = None
X, Y, W, H = 600, 300, 400, 240


class WNDCLASSEXW(ctypes.Structure):
    _fields_ = [("cbSize", ctypes.c_uint), ("style", ctypes.c_uint),
                ("lpfnWndProc", WNDPROC), ("cbClsExtra", ctypes.c_int),
                ("cbWndExtra", ctypes.c_int), ("hInstance", wt.HINSTANCE),
                ("hIcon", wt.HICON), ("hCursor", wt.HANDLE),
                ("hbrBackground", wt.HBRUSH), ("lpszMenuName", wt.LPCWSTR),
                ("lpszClassName", wt.LPCWSTR), ("hIconSm", wt.HICON)]


def wndproc(h, msg, wp, lp):
    if msg == WM_PAINT:
        hdc = u32.BeginPaint(h, None)
        r = wt.RECT(0, 0, W, H)
        u32.FillRect(hdc, ctypes.byref(r), ctypes.c_void_p(BRUSH))
        u32.EndPaint(h, None)
        return 0
    return u32.DefWindowProcW(h, msg, wp, lp)


def capture(x, y, w, h):
    src = u32.GetDC(None)
    mem = g32.CreateCompatibleDC(src)
    bmp = g32.CreateCompatibleBitmap(src, w, h)
    g32.SelectObject(mem, bmp)
    g32.BitBlt(mem, 0, 0, w, h, src, x, y, 0x00CC0020 | 0x40000000)

    class BIH(ctypes.Structure):
        _fields_ = [("biSize", wt.DWORD), ("biWidth", wt.LONG),
                    ("biHeight", wt.LONG), ("biPlanes", wt.WORD),
                    ("biBitCount", wt.WORD), ("biCompression", wt.DWORD),
                    ("biSizeImage", wt.DWORD), ("biXPelsPerMeter", wt.LONG),
                    ("biYPelsPerMeter", wt.LONG), ("biClrUsed", wt.DWORD),
                    ("biClrImportant", wt.DWORD)]

    class BI(ctypes.Structure):
        _fields_ = [("bmiHeader", BIH), ("bmiColors", wt.DWORD * 3)]

    bi = BI()
    bi.bmiHeader.biSize = ctypes.sizeof(BIH)
    bi.bmiHeader.biWidth = w
    bi.bmiHeader.biHeight = -h
    bi.bmiHeader.biPlanes = 1
    bi.bmiHeader.biBitCount = 32
    buf = ctypes.create_string_buffer(w * h * 4)
    g32.GetDIBits(mem, bmp, 0, h, buf, ctypes.byref(bi), 0)
    return np.frombuffer(buf.raw, np.uint8).reshape(h, w, 4)[:, :, :3]


def main():
    global BRUSH
    ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    BRUSH = g32.CreateSolidBrush(0x00FF00FF)
    hinst = k32.GetModuleHandleW(None)
    print(f"hinst 0x{hinst:016X}")

    WP = WNDPROC(wndproc)
    wc = WNDCLASSEXW()
    wc.cbSize = ctypes.sizeof(WNDCLASSEXW)
    wc.lpfnWndProc = WP
    wc.hInstance = hinst
    wc.lpszClassName = "probe_min"
    atom = u32.RegisterClassExW(ctypes.byref(wc))
    print(f"RegisterClassExW atom={atom} err={ctypes.get_last_error()}")

    hwnd = u32.CreateWindowExW(WS_EX_TOPMOST | WS_EX_TOOLWINDOW, "probe_min",
                               "PROBE_MIN", WS_POPUP, X, Y, W, H, None, None,
                               hinst, None)
    print(f"CreateWindowExW hwnd=0x{hwnd or 0:X} err={ctypes.get_last_error()}")
    if not hwnd:
        return
    u32.ShowWindow(hwnd, 8)
    r = wt.RECT()
    u32.GetWindowRect(hwnd, ctypes.byref(r))
    print(f"visible={bool(u32.IsWindowVisible(hwnd))} rect=({r.left},{r.top})"
          f"-({r.right},{r.bottom})")

    t0 = time.time()
    while time.time() - t0 < 2.0:
        m = wt.MSG()
        while u32.PeekMessageW(ctypes.byref(m), None, 0, 0, 1):
            u32.TranslateMessage(ctypes.byref(m))
            u32.DispatchMessageW(ctypes.byref(m))
        u32.InvalidateRect(hwnd, None, False)
        time.sleep(0.02)

    img = capture(X, Y, W, H)
    hit = ((img[:, :, 2] > 200) & (img[:, :, 1] < 90) &
           (img[:, :, 0] > 200)).sum()
    mean = img.mean()
    print(f"capture mean={mean:.1f}  magenta pixels={int(hit)} / {W*H}")
    import cv2
    cv2.imwrite(r"obj\probe_min.png", img)
    u32.DestroyWindow(hwnd)


if __name__ == "__main__":
    main()
