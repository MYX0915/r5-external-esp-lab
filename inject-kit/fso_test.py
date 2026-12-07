"""fso_test.py -- confirm fullscreen-optimisation (DirectFlip) is what hides us.

Resizes the game window to something smaller than the screen (DirectFlip cannot
be used any more), then puts a magenta window on top of it and reads the colour
back with GetPixel. If the point now reads magenta, the diagnosis is confirmed
and the fix is to disable fullscreen optimisations for the game exe.
"""

import ctypes
import ctypes.wintypes as wt
import sys
import time

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)

u32.FindWindowW.restype = wt.HWND
u32.FindWindowW.argtypes = [wt.LPCWSTR, wt.LPCWSTR]
u32.SetWindowPos.argtypes = [wt.HWND, wt.HWND, ctypes.c_int, ctypes.c_int,
                             ctypes.c_int, ctypes.c_int, ctypes.c_uint]
u32.GetWindowRect.argtypes = [wt.HWND, ctypes.POINTER(wt.RECT)]
u32.GetDC.restype = wt.HDC
u32.GetDC.argtypes = [wt.HWND]
u32.ReleaseDC.argtypes = [wt.HWND, wt.HDC]
g32.GetPixel.restype = wt.DWORD
g32.GetPixel.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int]

SWP_NOZORDER = 0x0004
SWP_NOACTIVATE = 0x0010
SWP_SHOWWINDOW = 0x0040


def px(x, y):
    dc = u32.GetDC(None)
    v = g32.GetPixel(dc, x, y)
    u32.ReleaseDC(None, dc)
    return (v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF)


def main():
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()
    game = u32.FindWindowW(None, "Apex Legends")
    if not game:
        print("no apex window")
        return
    r = wt.RECT()
    u32.GetWindowRect(game, ctypes.byref(r))
    print(f"game before: {r.right - r.left}x{r.bottom - r.top} "
          f"at ({r.left},{r.top})")
    mode = sys.argv[1] if len(sys.argv) > 1 else "shrink"
    if mode == "shrink":
        ok = u32.SetWindowPos(game, None, 30, 30, 1600, 900,
                              SWP_NOZORDER | SWP_NOACTIVATE | SWP_SHOWWINDOW)
        time.sleep(1.2)
        u32.GetWindowRect(game, ctypes.byref(r))
        print(f"game after:  {r.right - r.left}x{r.bottom - r.top} "
              f"at ({r.left},{r.top})  ok={bool(ok)}")
    print("pixels now (inside the game window):")
    for p in ((200, 200), (600, 400), (1000, 500)):
        print(f"   {p} RGB={px(*p)}")


if __name__ == "__main__":
    main()
