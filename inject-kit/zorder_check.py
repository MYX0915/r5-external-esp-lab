"""zorder_check.py -- is our overlay window above the game in the z-order?

Creates a topmost magenta window, then walks the global z-order chain
(GetTopWindow -> GW_HWNDNEXT) and reports where the game and our window sit.
If ours is above the game yet still invisible on screen, the display path
(independent flip / MPO) is bypassing composition and no external window can
ever be shown -- only an in-process Present hook can.
"""

import ctypes
import ctypes.wintypes as wt
import time

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)

WS_EX_TOPMOST = 0x00000008
WS_EX_TOOLWINDOW = 0x00000080
WS_POPUP = 0x80000000
WM_PAINT = 0x000F
DWMWA_CLOAKED = 14

u32.GetTopWindow.restype = wt.HWND
u32.GetTopWindow.argtypes = [wt.HWND]
u32.GetWindow.restype = wt.HWND
u32.GetWindow.argtypes = [wt.HWND, ctypes.c_uint]
u32.GetWindowTextLengthW.argtypes = [wt.HWND]
u32.GetWindowTextW.argtypes = [wt.HWND, wt.LPWSTR, ctypes.c_int]
u32.GetClassNameW.argtypes = [wt.HWND, wt.LPWSTR, ctypes.c_int]
u32.CreateWindowExW.restype = wt.HWND
u32.CreateWindowExW.argtypes = [wt.DWORD, wt.LPCWSTR, wt.LPCWSTR, wt.DWORD,
                                ctypes.c_int, ctypes.c_int, ctypes.c_int,
                                ctypes.c_int, wt.HWND, wt.HMENU, wt.HINSTANCE,
                                ctypes.c_void_p]
u32.RegisterClassW.argtypes = [ctypes.c_void_p]
u32.FillRect.argtypes = [wt.HDC, ctypes.c_void_p, ctypes.c_void_p]
u32.BeginPaint.restype = wt.HDC
u32.BeginPaint.argtypes = [wt.HWND, ctypes.c_void_p]
u32.EndPaint.argtypes = [wt.HWND, ctypes.c_void_p]
g32.CreateSolidBrush.restype = ctypes.c_void_p
g32.CreateSolidBrush.argtypes = [wt.DWORD]
g32.SelectObject.restype = wt.HGDIOBJ
g32.SelectObject.argtypes = [wt.HDC, wt.HGDIOBJ]

WNDPROC = ctypes.WINFUNCTYPE(ctypes.c_ssize_t, wt.HWND, ctypes.c_uint,
                             ctypes.c_uint, ctypes.c_ssize_t)
u32.DefWindowProcW.restype = ctypes.c_ssize_t
u32.DefWindowProcW.argtypes = [wt.HWND, ctypes.c_uint, ctypes.c_uint,
                               ctypes.c_ssize_t]

BRUSH = None


def wndproc(h, msg, wp, lp):
    if msg == WM_PAINT:
        hdc = u32.BeginPaint(h, None)
        r = wt.RECT(0, 0, 300, 200)
        u32.FillRect(hdc, ctypes.byref(r), ctypes.c_void_p(BRUSH))
        u32.EndPaint(h, None)
        return 0
    return u32.DefWindowProcW(h, msg, wp, lp)


def title_of(h):
    n = u32.GetWindowTextLengthW(h) + 2
    b = ctypes.create_unicode_buffer(n)
    u32.GetWindowTextW(h, b, n)
    c = ctypes.create_unicode_buffer(128)
    u32.GetClassNameW(h, c, 128)
    return b.value, c.value


def main():
    global BRUSH
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()
    BRUSH = g32.CreateSolidBrush(0x00FF00FF)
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
    wc.lpszClassName = "zcheck"
    u32.RegisterClassW(ctypes.byref(wc))
    hwnd = u32.CreateWindowExW(WS_EX_TOPMOST | WS_EX_TOOLWINDOW, "zcheck",
                               "ZCHECK_OVERLAY", WS_POPUP, 700, 380, 300, 200,
                               None, None, hinst, None)
    u32.ShowWindow(hwnd, 8)
    time.sleep(0.3)

    print(f"our window 0x{hwnd:X}")
    h = u32.GetTopWindow(None)
    idx = 0
    ours = game_idx = game_hwnd = None
    shown = 0
    while h:
        t, c = title_of(h)
        if h == hwnd:
            ours = idx
        if t == "Apex Legends":
            game_idx = idx
            game_hwnd = h
        if shown < 14 and (t or idx < 6):
            print(f"  [{idx:2d}] 0x{h:X} {c[:22]:24s} {t[:40]}")
            shown += 1
        h = u32.GetWindow(h, 2)     # GW_HWNDNEXT
        idx += 1
        if idx > 400:
            break

    print(f"\nz-order: ours index={ours}  game index={game_idx}  "
          f"(0 = topmost)")
    if ours is not None and game_idx is not None:
        print("  our window is ABOVE the game" if ours < game_idx else
              "  our window is BELOW the game")
    if game_hwnd:
        cl = ctypes.c_int(0)
        ctypes.WinDLL("dwmapi").DwmGetWindowAttribute(
            game_hwnd, DWMWA_CLOAKED, ctypes.byref(cl), ctypes.sizeof(cl))
        print(f"  game DWMWA_CLOAKED={cl.value} (nonzero = hidden by DWM)")
    time.sleep(1.0)
    u32.DestroyWindow(hwnd)


if __name__ == "__main__":
    main()
