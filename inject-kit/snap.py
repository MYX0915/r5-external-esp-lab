import ctypes
import ctypes.wintypes as wt
import time

import cv2
import dxcam

u32 = ctypes.WinDLL("user32")


def find_game():
    found = [0]
    EP = ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)

    def cb(h, _):
        if not u32.IsWindowVisible(h):
            return True
        n = u32.GetWindowTextLengthW(h)
        if n <= 0:
            return True
        b = ctypes.create_unicode_buffer(n + 1)
        u32.GetWindowTextW(h, b, n + 1)
        if "Apex Legends" in b.value:
            found[0] = h
            return False
        return True

    u32.EnumWindows(EP(cb), 0)
    return found[0]


def main():
    h = find_game()
    if h:
        r = wt.RECT()
        u32.GetClientRect(h, ctypes.byref(r))
        pt = wt.POINT(0, 0)
        u32.ClientToScreen(h, ctypes.byref(pt))
        w, hh = r.right - r.left, r.bottom - r.top
        print(f"[+] game client ({pt.x},{pt.y}) {w}x{hh}")
    else:
        pt = wt.POINT(0, 0)
        w = u32.GetSystemMetrics(0)
        hh = u32.GetSystemMetrics(1)
        print("[+] no game window, full desktop")

    cam = dxcam.create(region=(pt.x, pt.y, pt.x + w, pt.y + hh),
                       output_color="BGR")
    cam.start(target_fps=30, video_mode=True)
    time.sleep(0.5)
    for i in range(4):
        img = cam.get_latest_frame()
        if img is not None:
            cv2.imwrite(rf"obj\snap{i}.png", img)
            print(f"  snap{i} saved  mean={img.mean():.1f}")
        time.sleep(1.2)
    cam.stop()
    cam.release()


if __name__ == "__main__":
    main()
