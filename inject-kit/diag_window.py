"""diag_window.py -- why is the overlay window not on screen?

Reports the game window and our overlay window: rects, styles, visibility,
z-order neighbours, and whether the game is the foreground window. That tells
exclusive fullscreen apart from a z-order or colour-key problem.
"""

import ctypes
import ctypes.wintypes as wt

u32 = ctypes.WinDLL("user32", use_last_error=True)

u32.GetWindowLongW.restype = ctypes.c_long
u32.GetWindowLongW.argtypes = [wt.HWND, ctypes.c_int]
u32.GetForegroundWindow.restype = wt.HWND
u32.GetWindowRect.argtypes = [wt.HWND, ctypes.POINTER(wt.RECT)]
u32.GetClientRect.argtypes = [wt.HWND, ctypes.POINTER(wt.RECT)]
u32.GetWindowTextW.argtypes = [wt.HWND, wt.LPWSTR, ctypes.c_int]
u32.GetWindowTextLengthW.argtypes = [wt.HWND]
u32.IsWindowVisible.argtypes = [wt.HWND]
u32.GetWindow.argtypes = [wt.HWND, ctypes.c_uint]
u32.GetWindow.restype = wt.HWND
u32.GetClassNameW.argtypes = [wt.HWND, wt.LPWSTR, ctypes.c_int]
u32.GetWindowLongPtrW.restype = ctypes.c_ssize_t
u32.GetWindowLongPtrW.argtypes = [wt.HWND, ctypes.c_int]

GWL_STYLE = -16
GWL_EXSTYLE = -20
WS_POPUP = 0x80000000
WS_CAPTION = 0x00C00000
WS_THICKFRAME = 0x00040000
WS_EX_TOPMOST = 0x00000008
WS_EX_LAYERED = 0x00080000


def info(h, label):
    r = wt.RECT()
    c = wt.RECT()
    u32.GetWindowRect(h, ctypes.byref(r))
    u32.GetClientRect(h, ctypes.byref(c))
    n = u32.GetWindowTextLengthW(h) + 2
    b = ctypes.create_unicode_buffer(n)
    u32.GetWindowTextW(h, b, n)
    cn = ctypes.create_unicode_buffer(256)
    u32.GetClassNameW(h, cn, 256)
    st = u32.GetWindowLongPtrW(h, GWL_STYLE)
    ex = u32.GetWindowLongPtrW(h, GWL_EXSTYLE)
    print(f"\n[{label}] hwnd 0x{h:X}  {b.value!r}  class={cn.value!r}")
    print(f"   window rect ({r.left},{r.top})-({r.right},{r.bottom})  "
          f"{r.right - r.left}x{r.bottom - r.top}")
    print(f"   client {c.right}x{c.bottom}   visible={bool(u32.IsWindowVisible(h))}")
    print(f"   style 0x{st & 0xFFFFFFFF:08X}  exstyle 0x{ex & 0xFFFFFFFF:08X}"
          f"  popup={bool(st & WS_POPUP)} caption={bool(st & WS_CAPTION)}"
          f" thick={bool(st & WS_THICKFRAME)} topmost={bool(ex & WS_EX_TOPMOST)}"
          f" layered={bool(ex & WS_EX_LAYERED)}")
    prev = u32.GetWindow(h, 3)   # GW_HWNDPREV
    nxt = u32.GetWindow(h, 2)    # GW_HWNDNEXT
    print(f"   z: above=0x{prev:X}  below=0x{nxt:X}")


def main():
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()

    sw = u32.GetSystemMetrics(0)
    sh = u32.GetSystemMetrics(1)
    print(f"screen {sw}x{sh}")
    fg = u32.GetForegroundWindow()
    print(f"foreground 0x{fg:X}")

    EP = ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)
    games, over = [], []

    def cb(h, _):
        n = u32.GetWindowTextLengthW(h)
        if n <= 0:
            return True
        b = ctypes.create_unicode_buffer(n + 1)
        u32.GetWindowTextW(h, b, n + 1)
        if "Apex Legends" in b.value:
            games.append(h)
        if "skel9" in b.value:
            over.append(h)
        return True

    u32.EnumWindows(EP(cb), 0)
    print(f"apex windows {[hex(h) for h in games]}  "
          f"overlay windows {[hex(h) for h in over]}")
    for h in games:
        info(h, "APEX")
    for h in over:
        info(h, "OVERLAY")
    if games and over:
        r = wt.RECT()
        u32.GetWindowRect(over[0], ctypes.byref(r))
        print(f"\noverlay size matches screen: "
              f"{r.right - r.left == sw and r.bottom - r.top == sh}")


if __name__ == "__main__":
    main()
