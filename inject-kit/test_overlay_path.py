"""test_overlay_path.py -- what actually reaches the screen over Apex?

Probes, each captured back with GDI BitBlt + CAPTUREBLT:

  A  plain topmost popup, solid magenta, no parent
  B  layered + black colour key, white rectangle
  C  popup owned by the game window (GWLP_HWNDPARENT) + TOOLWINDOW/NOACTIVATE,
     solid magenta -- the shape ovl.exe uses
  D  C plus WS_EX_LAYERED with LWA_ALPHA=255 and DwmExtendFrameIntoClientArea,
     exactly like ovl.exe

usage: python test_overlay_path.py A|B|C|D
"""

import ctypes
import ctypes.wintypes as wt
import sys
import time

import numpy as np

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)
dwm = ctypes.WinDLL("dwmapi")

WNDPROC = ctypes.WINFUNCTYPE(ctypes.c_ssize_t, wt.HWND, ctypes.c_uint,
                             ctypes.c_uint, ctypes.c_ssize_t)
WM_PAINT = 0x000F
WS_EX_LAYERED = 0x00080000
WS_EX_TRANSPARENT = 0x00000020
WS_EX_TOPMOST = 0x00000008
WS_EX_TOOLWINDOW = 0x00000080
WS_EX_NOACTIVATE = 0x08000000
WS_POPUP = 0x80000000
LWA_COLORKEY = 0x00000001
LWA_ALPHA = 0x00000002
SRCCOPY = 0x00CC0020
CAPTUREBLT = 0x40000000
GWL_EXSTYLE = -20
GWLP_HWNDPARENT = -8

u32.DefWindowProcW.restype = ctypes.c_ssize_t
u32.DefWindowProcW.argtypes = [wt.HWND, ctypes.c_uint, ctypes.c_uint,
                               ctypes.c_ssize_t]
u32.CreateWindowExW.restype = wt.HWND
u32.CreateWindowExW.argtypes = [wt.DWORD, wt.LPCWSTR, wt.LPCWSTR, wt.DWORD,
                                ctypes.c_int, ctypes.c_int, ctypes.c_int,
                                ctypes.c_int, wt.HWND, wt.HMENU, wt.HINSTANCE,
                                ctypes.c_void_p]
u32.RegisterClassW.argtypes = [ctypes.c_void_p]
u32.SetLayeredWindowAttributes.argtypes = [wt.HWND, wt.DWORD, ctypes.c_ubyte,
                                           wt.DWORD]
u32.SetWindowLongPtrA.restype = ctypes.c_ssize_t
u32.SetWindowLongPtrA.argtypes = [wt.HWND, ctypes.c_int, ctypes.c_ssize_t]
u32.BeginPaint.restype = wt.HDC
u32.BeginPaint.argtypes = [wt.HWND, ctypes.c_void_p]
u32.EndPaint.argtypes = [wt.HWND, ctypes.c_void_p]
u32.InvalidateRect.argtypes = [wt.HWND, ctypes.c_void_p, wt.BOOL]
u32.FillRect.argtypes = [wt.HDC, ctypes.c_void_p, ctypes.c_void_p]
u32.PeekMessageW.argtypes = [ctypes.POINTER(wt.MSG), wt.HWND, ctypes.c_uint,
                             ctypes.c_uint, ctypes.c_uint]
u32.TranslateMessage.argtypes = [ctypes.POINTER(wt.MSG)]
u32.DispatchMessageW.argtypes = [ctypes.POINTER(wt.MSG)]
u32.GetWindowTextLengthW.argtypes = [wt.HWND]
u32.GetWindowTextW.argtypes = [wt.HWND, wt.LPWSTR, ctypes.c_int]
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


class MARGINS(ctypes.Structure):
    _fields_ = [("cxLeftWidth", ctypes.c_int), ("cxRightWidth", ctypes.c_int),
                ("cyTopHeight", ctypes.c_int), ("cyBottomHeight",
                                                ctypes.c_int)]


class BITMAPINFOHEADER(ctypes.Structure):
    _fields_ = [("biSize", wt.DWORD), ("biWidth", wt.LONG),
                ("biHeight", wt.LONG), ("biPlanes", wt.WORD),
                ("biBitCount", wt.WORD), ("biCompression", wt.DWORD),
                ("biSizeImage", wt.DWORD), ("biXPelsPerMeter", wt.LONG),
                ("biYPelsPerMeter", wt.LONG), ("biClrUsed", wt.DWORD),
                ("biClrImportant", wt.DWORD)]


class BITMAPINFO(ctypes.Structure):
    _fields_ = [("bmiHeader", BITMAPINFOHEADER), ("bmiColors", wt.DWORD * 3)]


def capture(x, y, w, h):
    src = u32.GetDC(None)
    mem = g32.CreateCompatibleDC(src)
    bmp = g32.CreateCompatibleBitmap(src, w, h)
    g32.SelectObject(mem, bmp)
    g32.BitBlt(mem, 0, 0, w, h, src, x, y, SRCCOPY | CAPTUREBLT)
    bi = BITMAPINFO()
    bi.bmiHeader.biSize = ctypes.sizeof(BITMAPINFOHEADER)
    bi.bmiHeader.biWidth = w
    bi.bmiHeader.biHeight = -h
    bi.bmiHeader.biPlanes = 1
    bi.bmiHeader.biBitCount = 32
    buf = ctypes.create_string_buffer(w * h * 4)
    g32.GetDIBits(mem, bmp, 0, h, buf, ctypes.byref(bi), 0)
    return np.frombuffer(buf.raw, np.uint8).reshape(h, w, 4)[:, :, :3]


def find_game():
    found = [0]
    EP = ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)

    def cb(h, _):
        n = u32.GetWindowTextLengthW(h)
        if n <= 0:
            return True
        b = ctypes.create_unicode_buffer(n + 1)
        u32.GetWindowTextW(h, b, n + 1)
        if b.value == "Apex Legends":
            found[0] = h
            return False
        return True

    u32.EnumWindows(EP(cb), 0)
    return found[0]


MODE = "A"
BRUSH = None
WHITE_BRUSH = None


def wndproc(h, msg, wp, lp):
    if msg == WM_PAINT:
        hdc = u32.BeginPaint(h, None)
        r = wt.RECT(0, 0, 300, 200)
        u32.FillRect(hdc, ctypes.byref(r), ctypes.c_void_p(BRUSH))
        if MODE == "B":
            r2 = wt.RECT(50, 50, 250, 150)
            u32.FillRect(hdc, ctypes.byref(r2),
                         ctypes.c_void_p(WHITE_BRUSH))
        u32.EndPaint(h, None)
        return 0
    return u32.DefWindowProcW(h, msg, wp, lp)


def main():
    global MODE, BRUSH, WHITE_BRUSH
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()
    MODE = (sys.argv[1] if len(sys.argv) > 1 else "A").upper()
    MAGENTA, BLACK, WHITE = 0x00FF00FF, 0x00000000, 0x00FFFFFF
    BRUSH = g32.CreateSolidBrush(BLACK if MODE == "B" else MAGENTA)
    WHITE_BRUSH = g32.CreateSolidBrush(WHITE)
    hinst = ctypes.WinDLL("kernel32").GetModuleHandleW(None)

    class WC(ctypes.Structure):
        _fields_ = [("style", ctypes.c_uint), ("lpfnWndProc", WNDPROC),
                    ("cbClsExtra", ctypes.c_int),
                    ("cbWndExtra", ctypes.c_int), ("hInstance", wt.HINSTANCE),
                    ("hIcon", wt.HICON), ("hCursor", wt.HANDLE),
                    ("hbrBackground", wt.HBRUSH),
                    ("lpszMenuName", wt.LPCWSTR),
                    ("lpszClassName", wt.LPCWSTR)]

    WP = WNDPROC(wndproc)
    wc = WC()
    wc.lpfnWndProc = WP
    wc.hInstance = hinst
    wc.lpszClassName = "ovtest"
    u32.RegisterClassW(ctypes.byref(wc))

    ex = WS_EX_TOPMOST
    if MODE == "B":
        ex |= WS_EX_LAYERED | WS_EX_TRANSPARENT
    if MODE in ("C", "D"):
        ex |= WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE
        if MODE == "D":
            ex |= WS_EX_LAYERED
    hwnd = u32.CreateWindowExW(ex, "ovtest", "ovtest", WS_POPUP,
                               700, 400, 300, 200, None, None, hinst, None)
    game = find_game()
    if MODE in ("C", "D") and game:
        u32.SetWindowLongPtrA(hwnd, GWLP_HWNDPARENT, game)
    if MODE == "B":
        u32.SetLayeredWindowAttributes(hwnd, BLACK, 0, LWA_COLORKEY)
    if MODE == "D":
        u32.SetLayeredWindowAttributes(hwnd, 0, 255, LWA_ALPHA)
        m = MARGINS(-1, -1, -1, -1)
        dwm.DwmExtendFrameIntoClientArea(hwnd, ctypes.byref(m))
    u32.ShowWindow(hwnd, 8)

    t0 = time.time()
    while time.time() - t0 < 2.5:
        m = wt.MSG()
        while u32.PeekMessageW(ctypes.byref(m), None, 0, 0, 1):
            u32.TranslateMessage(ctypes.byref(m))
            u32.DispatchMessageW(ctypes.byref(m))
        u32.InvalidateRect(hwnd, None, False)
        time.sleep(0.02)

    img = capture(700, 400, 300, 200)
    if MODE == "B":
        hit = ((img[:, :, 0] > 200) & (img[:, :, 1] > 200) &
               (img[:, :, 2] > 200)).sum()
        label = "white rect in layered window"
    else:
        hit = ((img[:, :, 2] > 200) & (img[:, :, 1] < 90) &
               (img[:, :, 0] > 200)).sum()
        label = "magenta fill"
    print(f"mode {MODE} ({label}): hit pixels = {int(hit)} "
          f"{'VISIBLE' if hit > 5000 else 'NOT VISIBLE'}")
    u32.DestroyWindow(hwnd)


if __name__ == "__main__":
    main()
