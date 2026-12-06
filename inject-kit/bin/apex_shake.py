"""apex_shake.py -- 抖枪（独立版，无任何依赖）

按住左键时按方形轨迹反复微移鼠标，一个周期 6ms，四步净位移为 0，
只让准星在小方块内抖动，不产生方向偏移。

只用到 Python 标准库（ctypes），不需要 pywin32，不读游戏内存，
不碰驱动，游戏开不开都能运行。

热键
    F3      开关
    F5/F6   幅度 +/-1
    END     退出

用法
    python apex_shake.py            默认 R=2
    python apex_shake.py 3          幅度 3
    python apex_shake.py 3 1 2      幅度 3，半拍 1ms / 2ms

原作者思路：B站 cv15694344（罗技 G HUB Lua 版）
"""

import ctypes
import ctypes.wintypes as wt
import sys
import time

u32 = ctypes.WinDLL("user32", use_last_error=True)
winmm = ctypes.WinDLL("winmm")

u32.GetAsyncKeyState.restype = ctypes.c_short
u32.GetAsyncKeyState.argtypes = [ctypes.c_int]
u32.SendInput.restype = wt.UINT
u32.SendInput.argtypes = [wt.UINT, ctypes.c_void_p, ctypes.c_int]

VK_LBUTTON = 0x01
VK_F3 = 0x72
VK_F5 = 0x74
VK_F6 = 0x75
VK_END = 0x23

INPUT_MOUSE = 0
MOUSEEVENTF_MOVE = 0x0001

ULONG_PTR = (ctypes.c_ulonglong if ctypes.sizeof(ctypes.c_void_p) == 8
             else ctypes.c_ulong)


class MOUSEINPUT(ctypes.Structure):
    _fields_ = [("dx", ctypes.c_long), ("dy", ctypes.c_long),
                ("mouseData", wt.DWORD), ("dwFlags", wt.DWORD),
                ("time", wt.DWORD), ("dwExtraInfo", ULONG_PTR)]


class _U(ctypes.Union):
    _fields_ = [("mi", MOUSEINPUT)]


class INPUT(ctypes.Structure):
    _fields_ = [("type", wt.DWORD), ("u", _U)]


def move(dx, dy):
    inp = INPUT()
    inp.type = INPUT_MOUSE
    inp.u.mi.dx = dx
    inp.u.mi.dy = dy
    inp.u.mi.dwFlags = MOUSEEVENTF_MOVE
    u32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(INPUT))


def main():
    amp = int(sys.argv[1]) if len(sys.argv) > 1 else 2
    t0 = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    t1 = int(sys.argv[3]) if len(sys.argv) > 3 else 2
    s0, s1 = t0 / 1000.0, t1 / 1000.0

    # 不提高定时器精度的话，1ms/2ms 的 Sleep 会变成 15.6ms，
    # 整个周期会慢十倍，图案完全变形。
    winmm.timeBeginPeriod(1)

    enabled = True
    prev = {}

    def latch(vk):
        d = bool(u32.GetAsyncKeyState(vk) & 0x8000)
        was = prev.get(vk, False)
        prev[vk] = d
        return d and not was

    print("=" * 46)
    print("  Apex 抖枪   R=%d  周期 %dms" % (amp, 2 * (t0 + t1)))
    print("=" * 46)
    print("  按住左键 = 抖枪")
    print("  F3 开关    F5/F6 幅度 +/-1")
    print("  END 退出")
    print("-" * 46)

    try:
        while True:
            if u32.GetAsyncKeyState(VK_END) & 0x8000:
                break
            if latch(VK_F3):
                enabled = not enabled
                print("[+] %s" % ("开启" if enabled else "关闭"), flush=True)
            if latch(VK_F5):
                amp = min(20, amp + 1)
                print("[+] R=%d" % amp, flush=True)
            if latch(VK_F6):
                amp = max(0, amp - 1)
                print("[+] R=%d" % amp, flush=True)

            if not enabled or amp <= 0:
                time.sleep(0.002)
                continue
            if not (u32.GetAsyncKeyState(VK_LBUTTON) & 0x8000):
                time.sleep(0.002)
                continue

            move(-amp, amp)
            time.sleep(s0)
            move(amp, amp)
            time.sleep(s1)
            move(amp, -amp)
            time.sleep(s0)
            move(-amp, -amp)
            time.sleep(s1)
    except KeyboardInterrupt:
        pass
    finally:
        winmm.timeEndPeriod(1)
        print("\n[+] 已退出")


if __name__ == "__main__":
    main()
