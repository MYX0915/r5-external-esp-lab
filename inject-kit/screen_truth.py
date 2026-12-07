"""screen_truth.py -- what is actually on screen at a given point.

WindowFromPoint tells us which window owns a screen point in the real z-order,
and GetPixel on the screen DC tells us the colour actually being displayed
there. Together they distinguish "our window is not on top" from "the capture
chain lies".
"""

import ctypes
import ctypes.wintypes as wt
import time

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)
k32 = ctypes.WinDLL("kernel32", use_last_error=True)

u32.WindowFromPoint.restype = wt.HWND
u32.WindowFromPoint.argtypes = [wt.POINT]
u32.GetDC.restype = wt.HDC
u32.GetDC.argtypes = [wt.HWND]
u32.ReleaseDC.argtypes = [wt.HWND, wt.HDC]
g32.GetPixel.restype = wt.DWORD
g32.GetPixel.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int]
u32.GetClassNameW.argtypes = [wt.HWND, wt.LPWSTR, ctypes.c_int]
u32.GetWindowTextLengthW.argtypes = [wt.HWND]
u32.GetWindowTextW.argtypes = [wt.HWND, wt.LPWSTR, ctypes.c_int]
u32.GetAncestor.restype = wt.HWND
u32.GetAncestor.argtypes = [wt.HWND, ctypes.c_uint]


def desc(h):
    if not h:
        return "none"
    c = ctypes.create_unicode_buffer(128)
    u32.GetClassNameW(h, c, 128)
    n = u32.GetWindowTextLengthW(h) + 2
    b = ctypes.create_unicode_buffer(n)
    u32.GetWindowTextW(h, b, n)
    return f"0x{h:X} {c.value!r} {b.value[:40]!r}"


def px(x, y):
    dc = u32.GetDC(None)
    v = g32.GetPixel(dc, x, y)
    u32.ReleaseDC(None, dc)
    r, g, b = v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF
    return (r, g, b)


def main():
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()
    for pt in ((1000, 500), (400, 300), (1600, 200)):
        x, y = pt
        h = u32.WindowFromPoint(wt.POINT(x, y))
        print(f"({x},{y})  window={desc(h)}")
        print(f"        ancestor={desc(u32.GetAncestor(h, 2))}")
        print(f"        pixel  RGB={px(x, y)}")


if __name__ == "__main__":
    main()
