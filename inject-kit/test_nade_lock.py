"""test_nade_lock.py -- simulate Shift+LMB and watch the closed loop converge.

Uses SendInput to hold Shift and the left button while the overlay's aiming
thread runs, then reads the log to see whether the pitch keeps moving after the
target box has left the crosshair (that is the bug the latch fixes).
"""

import ctypes
import ctypes.wintypes as wt
import time

u32 = ctypes.WinDLL("user32", use_last_error=True)

INPUT_MOUSE = 0
INPUT_KEYBOARD = 1
KEYEVENTF_KEYUP = 0x0002
MOUSEEVENTF_LEFTDOWN = 0x0002
MOUSEEVENTF_LEFTUP = 0x0004
VK_SHIFT = 0x10


class KEYBDINPUT(ctypes.Structure):
    _fields_ = [("wVk", wt.WORD), ("wScan", wt.WORD), ("dwFlags", wt.DWORD),
                ("time", wt.DWORD), ("dwExtraInfo", ctypes.c_size_t)]


class MOUSEINPUT(ctypes.Structure):
    _fields_ = [("dx", wt.LONG), ("dy", wt.LONG), ("mouseData", wt.DWORD),
                ("dwFlags", wt.DWORD), ("time", wt.DWORD),
                ("dwExtraInfo", ctypes.c_size_t)]


class INPUT(ctypes.Structure):
    class _U(ctypes.Union):
        _fields_ = [("ki", KEYBDINPUT), ("mi", MOUSEINPUT)]
    _anonymous_ = ("u",)
    _fields_ = [("type", wt.DWORD), ("u", _U)]


def key(vk, up=False):
    inp = INPUT(type=INPUT_KEYBOARD)
    inp.ki = KEYBDINPUT(wVk=vk, wScan=0,
                        dwFlags=KEYEVENTF_KEYUP if up else 0, time=0,
                        dwExtraInfo=0)
    u32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(INPUT))


def mouse(flag):
    inp = INPUT(type=INPUT_MOUSE)
    inp.mi = MOUSEINPUT(dx=0, dy=0, mouseData=0, dwFlags=flag, time=0,
                        dwExtraInfo=0)
    u32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(INPUT))


def main():
    print("按住 Shift + 左键 2.5 秒，观察闭环是否持续抬角 ...")
    key(VK_SHIFT, False)
    mouse(MOUSEEVENTF_LEFTDOWN)
    time.sleep(2.5)
    mouse(MOUSEEVENTF_LEFTUP)
    key(VK_SHIFT, True)
    print("已松开")


if __name__ == "__main__":
    main()
