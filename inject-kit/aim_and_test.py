"""aim_and_test.py -- aim at a dummy by mouse injection, then exercise the nade loop.

1. 用鼠标位移把准星转到某个敌方方框上（反复微调 + 读日志里的 box 判定命中）
2. 按住 Shift+左键 2 秒
3. 打印日志里的 pitch 序列，检查是否单调收敛到目标（而不是来回抖）
"""

import ctypes
import ctypes.wintypes as wt
import re
import time

u32 = ctypes.WinDLL("user32", use_last_error=True)
LOG = r"C:\ProgramData\ovl_dbg.txt"
INPUT_MOUSE = 0
MOUSEEVENTF_MOVE = 0x0001
MOUSEEVENTF_LEFTDOWN = 0x0002
MOUSEEVENTF_LEFTUP = 0x0004


class MOUSEINPUT(ctypes.Structure):
    _fields_ = [("dx", wt.LONG), ("dy", wt.LONG), ("mouseData", wt.DWORD),
                ("dwFlags", wt.DWORD), ("time", wt.DWORD),
                ("dwExtraInfo", ctypes.c_size_t)]


class INPUT(ctypes.Structure):
    _fields_ = [("type", wt.DWORD), ("mi", MOUSEINPUT)]


def move(dx):
    inp = INPUT(type=INPUT_MOUSE)
    inp.mi = MOUSEINPUT(dx=dx, dy=0, mouseData=0,
                        dwFlags=MOUSEEVENTF_MOVE, time=0, dwExtraInfo=0)
    u32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(INPUT))


def press(flag):
    inp = INPUT(type=INPUT_MOUSE)
    inp.mi = MOUSEINPUT(dx=0, dy=0, mouseData=0, dwFlags=flag, time=0,
                        dwExtraInfo=0)
    u32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(INPUT))


def key_shift(up=False):
    KEYBD = 1
    info = (INPUT * 1)()
    # 简化：用 keybd_event
    u32.keybd_event(0x10, 0, 2 if up else 0, 0)


def boxes():
    out = []
    for line in open(LOG, encoding="utf-8", errors="replace"):
        m = re.search(r"box=\(([-\d]+),([-\d]+)\)-\(([-\d]+),([-\d]+)\) "
                      r"d=[\d.]+ kind=0", line)
        if m:
            out.append(tuple(int(m.group(i)) for i in range(1, 5)))
    return out[-6:]


def aiming():
    bs = boxes()
    return any(b[0] <= 960 <= b[2] and b[1] <= 540 <= b[3] for b in bs), bs


def main():
    ok, bs = aiming()
    print("initial boxes:", bs, "on crosshair:", ok)
    # 扫一圈找目标：每次 +12px，最多 60 次
    for i in range(60):
        if ok:
            break
        move(12)
        time.sleep(0.06)
        ok, bs = aiming()
    print("aimed:", ok, "boxes:", bs)
    if not ok:
        print("could not line up with a box, abort")
        return

    n0 = sum(1 for _ in open(LOG, encoding="utf-8", errors="replace"))
    key_shift(False)
    press(MOUSEEVENTF_LEFTDOWN)
    time.sleep(2.0)
    press(MOUSEEVENTF_LEFTUP)
    key_shift(True)
    time.sleep(0.3)

    lines = open(LOG, encoding="utf-8", errors="replace").read().splitlines()
    print("\n--- nade log ---")
    for l in lines[n0:]:
        if "nade" in l:
            print(l)


if __name__ == "__main__":
    main()
