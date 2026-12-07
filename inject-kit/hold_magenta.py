"""hold_magenta.py -- show a magenta rectangle above everything for N seconds.

Ground truth for the overlay problem: capture APIs disagree about windows over
this game, so the only reliable test is a human looking at the screen.

usage: python hold_magenta.py [seconds]
"""

import ctypes
import ctypes.wintypes as wt
import sys
import time

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)

WM_PAINT = 0x000F
WS_EX_LAYERED = 0x00080000
WS_EX_TRANSPARENT = 0x00000020
WS_EX_TOPMOST = 0x00000008
WS_EX_TOOLWINDOW = 0x00000080
WS_POPUP = 0x80000000

WNDPROC = ctypes.WINFUNCTYPE(ctypes.c_ssize_t, wt.HWND, ctypes.c_uint,
                             ctypes.c_uint, ctypes.c_ssize_t)
u32.DefWindowProcW.restype = ctypes.c_ssize_t
u32.DefWindowProcW.argtypes = [wt.HWND, ctypes.c_uint, ctypes.c_uint,
                               ctypes.c_ssize_t]
u32.CreateWindowExW.restype = wt.HWND
u32.CreateWindowExW.argtypes = [wt.DWORD, wt.LPCWSTR, wt.LPCWSTR, wt.DWORD,
                                ctypes.c_int, ctypes.c_int, ctypes.c_int,
                                ctypes.c_int, wt.HWND, wt.HMENU, wt.HINSTANCE,
                                ctypes.c_void_p]
u32.RegisterClassW.argtypes = [ctypes.c_void_p]
u32.SetWindowPos.argtypes = [wt.HWND, wt.HWND, ctypes.c_int, ctypes.c_int,
                             ctypes.c_int, ctypes.c_int, ctypes.c_uint]
u32.FillRect.argtypes = [wt.HDC, ctypes.c_void_p, ctypes.c_void_p]
u32.BeginPaint.restype = wt.HDC
u32.BeginPaint.argtypes = [wt.HWND, ctypes.c_void_p]
u32.EndPaint.argtypes = [wt.HWND, ctypes.c_void_p]
u32.PeekMessageW.argtypes = [ctypes.POINTER(wt.MSG), wt.HWND, ctypes.c_uint,
                             ctypes.c_uint, ctypes.c_uint]
u32.DispatchMessageW.argtypes = [ctypes.POINTER(wt.MSG)]
u32.TranslateMessage.argtypes = [ctypes.POINTER(wt.MSG)]
g32.CreateSolidBrush.restype = ctypes.c_void_p
g32.CreateSolidBrush.argtypes = [wt.DWORD]
g32.SelectObject.restype = wt.HGDIOBJ
g32.SelectObject.argtypes = [wt.HDC, wt.HGDIOBJ]

BRUSH = None
WHITE = None
KEEP = 15


def wndproc(h, msg, wp, lp):
    if msg == WM_PAINT:
        hdc = u32.BeginPaint(h, None)
        r = wt.RECT(0, 0, 460, 300)
        u32.FillRect(hdc, ctypes.byref(r), ctypes.c_void_p(BRUSH))
        g32.SelectObject(hdc, ctypes.c_void_p(WHITE))
        for i, txt in enumerate(("OVERLAY TEST", "IF YOU SEE THIS",
                                 "WINDOWS CAN SHOW")):
            cv2_like_text(hdc, 20, 30 + i * 60, txt)
        u32.EndPaint(h, None)
        return 0
    return u32.DefWindowProcW(h, msg, wp, lp)


def cv2_like_text(hdc, x, y, txt):
    g32.TextOutW(hdc, x, y, txt, len(txt))


g32.TextOutW.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int, wt.LPCWSTR,
                         ctypes.c_int]
g32.SetBkMode.argtypes = [wt.HDC, ctypes.c_int]
g32.SetTextColor.argtypes = [wt.HDC, wt.DWORD]


def main():
    global BRUSH, WHITE
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()
    KEEP = int(sys.argv[1]) if len(sys.argv) > 1 else 15
    BRUSH = g32.CreateSolidBrush(0x00FF00FF)
    WHITE = g32.CreateSolidBrush(0x00FFFFFF)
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
    wc.lpszClassName = "magenta_hold"
    u32.RegisterClassW(ctypes.byref(wc))
    hwnd = u32.CreateWindowExW(WS_EX_TOPMOST | WS_EX_TOOLWINDOW, "magenta_hold",
                               "magenta_hold", WS_POPUP, 700, 380, 460, 300,
                               None, None, hinst, None)
    u32.ShowWindow(hwnd, 8)
    u32.SetWindowPos(hwnd, wt.HWND(-1), 700, 380, 460, 300, 0x40)
    print(f"magenta window shown for {KEEP}s at 700,380", flush=True)
    t0 = time.time()
    while time.time() - t0 < KEEP:
        m = wt.MSG()
        while u32.PeekMessageW(ctypes.byref(m), None, 0, 0, 1):
            u32.TranslateMessage(ctypes.byref(m))
            u32.DispatchMessageW(ctypes.byref(m))
        u32.SetWindowPos(hwnd, wt.HWND(-1), 700, 380, 460, 300, 0x40)
        u32.InvalidateRect(hwnd, None, False)
        time.sleep(0.03)
    u32.DestroyWindow(hwnd)
    print("done", flush=True)


if __name__ == "__main__":
    main()
