"""test_nade_arc.py -- drive the grenade preview end to end.

Reads the overlay's box log, puts the cursor inside an enemy box, then captures
the screen and looks for the arc colour. That exercises hover detection, the
ballistic solve and the projection without needing a human at the keyboard.
"""

import ctypes
import ctypes.wintypes as wt
import re
import time

import numpy as np

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32")

LOG = r"C:\ProgramData\ovl_dbg.txt"


def boxes():
    out = []
    pat = re.compile(r"cmd\[\d+\] box=\(([-\d]+),([-\d]+)\)-\(([-\d]+),([-\d]+)\) "
                     r"d=[\d.]+ kind=(\d+)")
    for line in open(LOG, encoding="utf-8", errors="replace"):
        m = pat.search(line)
        if m:
            x0, y0, x1, y1, kind = (int(m.group(1)), int(m.group(2)),
                                    int(m.group(3)), int(m.group(4)),
                                    int(m.group(5)))
            out.append((x0, y0, x1, y1, kind))
    return out


def client_origin():
    h = u32.FindWindowW(None, "mdump overlay")
    if not h:
        h = u32.FindWindowW(None, "Apex Legends")
    pt = wt.POINT(0, 0)
    if h:
        u32.ClientToScreen(h, ctypes.byref(pt))
    return pt.x, pt.y


def grab(x, y, w, h):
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
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()
    bs = [b for b in boxes() if b[4] == 0]
    if not bs:
        print("no enemy box in the overlay log (need an enemy on screen)")
        return
    x0, y0, x1, y1, _ = bs[-1]
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    ox, oy = client_origin()
    u32.SetCursorPos(ox + cx, oy + cy)
    print(f"cursor -> screen ({ox + cx},{oy + cy})  box=({x0},{y0})-({x1},{y1})")
    time.sleep(0.6)

    img = grab(0, 0, 1920, 1080)
    b = img[:, :, 0].astype(int)
    g = img[:, :, 1].astype(int)
    r = img[:, :, 2].astype(int)
    arc = (g > 200) & (r < 140) & (b < 160)
    print(f"arc-coloured pixels: {int(arc.sum())}")
    import cv2
    cv2.imwrite(r"obj\nade_arc.png", img)
    print("wrote obj\\nade_arc.png")


if __name__ == "__main__":
    main()
