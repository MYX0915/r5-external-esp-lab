"""verify_overlay.py -- ground-truth check that the overlay reaches the screen.

Counts the overlay pen colour in a GDI capture (CAPTUREBLT, so layered windows
are included) and also samples the display colour at a few points with
GetPixel, which reports what the monitors are really showing.
"""

import ctypes
import ctypes.wintypes as wt
import sys

import numpy as np

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)

SRCCOPY = 0x00CC0020
CAPTUREBLT = 0x40000000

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
g32.GetPixel.restype = wt.DWORD
g32.GetPixel.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int]
u32.GetDC.restype = wt.HDC
u32.GetDC.argtypes = [wt.HWND]
u32.ReleaseDC.argtypes = [wt.HWND, wt.HDC]


class BIH(ctypes.Structure):
    _fields_ = [("biSize", wt.DWORD), ("biWidth", wt.LONG),
                ("biHeight", wt.LONG), ("biPlanes", wt.WORD),
                ("biBitCount", wt.WORD), ("biCompression", wt.DWORD),
                ("biSizeImage", wt.DWORD), ("biXPelsPerMeter", wt.LONG),
                ("biYPelsPerMeter", wt.LONG), ("biClrUsed", wt.DWORD),
                ("biClrImportant", wt.DWORD)]


class BI(ctypes.Structure):
    _fields_ = [("bmiHeader", BIH), ("bmiColors", wt.DWORD * 3)]


def capture(w, h):
    src = u32.GetDC(None)
    mem = g32.CreateCompatibleDC(src)
    bmp = g32.CreateCompatibleBitmap(src, w, h)
    g32.SelectObject(mem, bmp)
    g32.BitBlt(mem, 0, 0, w, h, src, 0, 0, SRCCOPY | CAPTUREBLT)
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
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()
    out = sys.argv[1] if len(sys.argv) > 1 else r"obj\verify.png"
    w = u32.GetSystemMetrics(0)
    h = u32.GetSystemMetrics(1)
    img = capture(w, h)
    b = img[:, :, 0].astype(int)
    g = img[:, :, 1].astype(int)
    r = img[:, :, 2].astype(int)
    green = (g > 170) & (r < 110) & (b < 110)
    magenta = (r > 200) & (g < 90) & (b > 200)
    print(f"capture {w}x{h} mean={img.mean():.1f}")
    print(f"  overlay-green pixels : {int(green.sum())}")
    print(f"  magenta pixels       : {int(magenta.sum())}")
    dx = u32.GetDC(None)
    pts = [(700, 380), (760, 450), (860, 500)]
    for x, y in pts:
        v = g32.GetPixel(dx, x, y)
        print(f"  GetPixel({x},{y}) RGB=({v & 0xFF},{(v >> 8) & 0xFF},"
              f"{(v >> 16) & 0xFF})")
    u32.ReleaseDC(None, dx)
    import cv2
    cv2.imwrite(out, img)
    print(f"  wrote {out}")


if __name__ == "__main__":
    main()
