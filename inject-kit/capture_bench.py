"""capture_bench.py -- compare capture backends

dxcam uses DXGI Desktop Duplication, which makes the GPU do a real copy every
frame. On this machine that contends with DirectML and slows inference from
9 ms to 40-55 ms.

GDI BitBlt reads the composited front buffer on the CPU instead, so the GPU is
left almost entirely to the model. This benchmark measures both.
"""

import ctypes
import ctypes.wintypes as wt
import time

import numpy as np

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)

SRCCOPY = 0x00CC0020
DIB_RGB_COLORS = 0
BI_RGB = 0


class BITMAPINFOHEADER(ctypes.Structure):
    _fields_ = [("biSize", wt.DWORD), ("biWidth", wt.LONG),
                ("biHeight", wt.LONG), ("biPlanes", wt.WORD),
                ("biBitCount", wt.WORD), ("biCompression", wt.DWORD),
                ("biSizeImage", wt.DWORD), ("biXPelsPerMeter", wt.LONG),
                ("biYPelsPerMeter", wt.LONG), ("biClrUsed", wt.DWORD),
                ("biClrImportant", wt.DWORD)]


class BITMAPINFO(ctypes.Structure):
    _fields_ = [("bmiHeader", BITMAPINFOHEADER),
                ("bmiColors", wt.DWORD * 3)]


u32.GetDC.restype = ctypes.c_void_p
u32.GetDC.argtypes = [wt.HWND]
u32.ReleaseDC.argtypes = [wt.HWND, ctypes.c_void_p]
g32.CreateCompatibleDC.restype = ctypes.c_void_p
g32.CreateCompatibleDC.argtypes = [ctypes.c_void_p]
g32.CreateDIBSection.restype = ctypes.c_void_p
g32.CreateDIBSection.argtypes = [ctypes.c_void_p, ctypes.POINTER(BITMAPINFO),
                                 wt.UINT, ctypes.POINTER(ctypes.c_void_p),
                                 wt.HANDLE, wt.DWORD]
g32.SelectObject.restype = ctypes.c_void_p
g32.SelectObject.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
g32.BitBlt.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int,
                       ctypes.c_int, ctypes.c_int, ctypes.c_void_p,
                       ctypes.c_int, ctypes.c_int, wt.DWORD]
g32.DeleteObject.argtypes = [ctypes.c_void_p]
g32.DeleteDC.argtypes = [ctypes.c_void_p]


class GdiCapture:
    """Screen capture through GDI BitBlt, CPU side only."""

    def __init__(self, x, y, w, h):
        self.x, self.y, self.w, self.h = x, y, w, h
        self.screen = u32.GetDC(None)
        self.mem = g32.CreateCompatibleDC(self.screen)
        bi = BITMAPINFO()
        bi.bmiHeader.biSize = ctypes.sizeof(BITMAPINFOHEADER)
        bi.bmiHeader.biWidth = w
        bi.bmiHeader.biHeight = -h          # top-down
        bi.bmiHeader.biPlanes = 1
        bi.bmiHeader.biBitCount = 32
        bi.bmiHeader.biCompression = BI_RGB
        self.bits = ctypes.c_void_p()
        self.bmp = g32.CreateDIBSection(self.screen, ctypes.byref(bi),
                                        DIB_RGB_COLORS,
                                        ctypes.byref(self.bits), None, 0)
        g32.SelectObject(self.mem, self.bmp)
        self.buf = (ctypes.c_ubyte * (w * h * 4)).from_address(self.bits.value)

    def grab(self):
        g32.BitBlt(self.mem, 0, 0, self.w, self.h, self.screen,
                   self.x, self.y, SRCCOPY)
        arr = np.frombuffer(self.buf, dtype=np.uint8).reshape(
            self.h, self.w, 4)
        return arr[:, :, :3]

    def close(self):
        g32.DeleteObject(self.bmp)
        g32.DeleteDC(self.mem)
        u32.ReleaseDC(None, self.screen)


def bench_dxcam(w, h, n=30):
    try:
        import dxcam
    except ImportError:
        return None
    cam = dxcam.create(region=(0, 0, w, h), output_color="BGR")
    cam.start(target_fps=60, video_mode=True)
    time.sleep(0.5)
    ts = []
    for _ in range(n):
        t0 = time.perf_counter()
        img = cam.get_latest_frame()
        ts.append((time.perf_counter() - t0) * 1000)
        if img is None:
            time.sleep(0.002)
    cam.stop()
    cam.release()
    ts.sort()
    return ts[len(ts) // 2]


def main():
    w, h = 1920, 1080
    cap = GdiCapture(0, 0, w, h)
    cap.grab()
    ts = []
    for _ in range(40):
        t0 = time.perf_counter()
        img = cap.grab()
        ts.append((time.perf_counter() - t0) * 1000)
    ts.sort()
    print(f"  GDI BitBlt   median {ts[len(ts)//2]:5.2f} ms   "
          f"min {ts[0]:5.2f}    shape {img.shape}")
    cap.close()

    d = bench_dxcam(w, h)
    if d is None:
        print("  dxcam not available")
    else:
        print(f"  dxcam        median {d:5.2f} ms")


if __name__ == "__main__":
    main()
