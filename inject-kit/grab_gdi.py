"""grab_gdi.py -- screen capture through GDI BitBlt with CAPTUREBLT.

DXGI desktop duplication (dxcam) does not composite layered windows, so an
invisible-looking capture proves nothing. BitBlt with CAPTUREBLT does include
them, which is what we need to tell "overlay is not on screen" apart from
"the capture tool cannot see the overlay".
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
g32.DeleteObject.argtypes = [wt.HGDIOBJ]
g32.DeleteDC.argtypes = [wt.HDC]
u32.GetDC.restype = wt.HDC
u32.GetDC.argtypes = [wt.HWND]
u32.ReleaseDC.argtypes = [wt.HWND, wt.HDC]


class BITMAPINFOHEADER(ctypes.Structure):
    _fields_ = [("biSize", wt.DWORD), ("biWidth", wt.LONG),
                ("biHeight", wt.LONG), ("biPlanes", wt.WORD),
                ("biBitCount", wt.WORD), ("biCompression", wt.DWORD),
                ("biSizeImage", wt.DWORD), ("biXPelsPerMeter", wt.LONG),
                ("biYPelsPerMeter", wt.LONG), ("biClrUsed", wt.DWORD),
                ("biClrImportant", wt.DWORD)]


class BITMAPINFO(ctypes.Structure):
    _fields_ = [("bmiHeader", BITMAPINFOHEADER), ("bmiColors", wt.DWORD * 3)]


def grab(x, y, w, h):
    src = u32.GetDC(None)
    mem = g32.CreateCompatibleDC(src)
    bmp = g32.CreateCompatibleBitmap(src, w, h)
    g32.SelectObject(mem, bmp)
    ok = g32.BitBlt(mem, 0, 0, w, h, src, x, y, SRCCOPY | CAPTUREBLT)
    bi = BITMAPINFO()
    bi.bmiHeader.biSize = ctypes.sizeof(BITMAPINFOHEADER)
    bi.bmiHeader.biWidth = w
    bi.bmiHeader.biHeight = -h
    bi.bmiHeader.biPlanes = 1
    bi.bmiHeader.biBitCount = 32
    buf = ctypes.create_string_buffer(w * h * 4)
    g32.GetDIBits(mem, bmp, 0, h, buf, ctypes.byref(bi), 0)
    g32.DeleteObject(bmp)
    g32.DeleteDC(mem)
    u32.ReleaseDC(None, src)
    arr = np.frombuffer(buf.raw, np.uint8).reshape(h, w, 4)
    return ok, arr[:, :, :3]


def main():
    try:
        ctypes.WinDLL('shcore').SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()
    out = sys.argv[1] if len(sys.argv) > 1 else r"obj\gdi_grab.png"
    w = u32.GetSystemMetrics(0)
    h = u32.GetSystemMetrics(1)
    ok, img = grab(0, 0, w, h)
    print(f"bitblt ok={bool(ok)}  {w}x{h}")
    import cv2
    cv2.imwrite(out, img)
    # count strongly green pixels (overlay pen colour)
    g = img[:, :, 1].astype(int)
    r = img[:, :, 2].astype(int)
    b = img[:, :, 0].astype(int)
    mask = (g > 180) & (r < 90) & (b < 90)
    print(f"green pixels: {int(mask.sum())}   wrote {out}")


if __name__ == "__main__":
    main()
