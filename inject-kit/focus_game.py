"""focus_game.py -- bring the game window to the foreground reliably.

SetForegroundWindow alone is often refused by Windows; attaching to the
foreground thread's input queue is the part that actually works.
"""

import ctypes
import ctypes.wintypes as wt
import time

u32 = ctypes.WinDLL("user32", use_last_error=True)
k32 = ctypes.WinDLL("kernel32")

u32.GetWindowThreadProcessId.argtypes = [wt.HWND, ctypes.POINTER(wt.DWORD)]
u32.GetWindowThreadProcessId.restype = wt.DWORD
u32.AttachThreadInput.argtypes = [wt.DWORD, wt.DWORD, wt.BOOL]
u32.SetForegroundWindow.argtypes = [wt.HWND]
u32.GetForegroundWindow.restype = wt.HWND
u32.ShowWindow.argtypes = [wt.HWND, ctypes.c_int]
u32.BringWindowToTop.argtypes = [wt.HWND]
u32.IsIconic.argtypes = [wt.HWND]


def main():
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()
    h = u32.FindWindowW(None, "Apex Legends")
    if not h:
        print("no apex window")
        return
    if u32.IsIconic(h):
        u32.ShowWindow(h, 9)
        time.sleep(0.4)
    fg = u32.GetForegroundWindow()
    fg_tid = u32.GetWindowThreadProcessId(fg, None)
    my_tid = k32.GetCurrentThreadId()
    game_tid = u32.GetWindowThreadProcessId(h, None)
    u32.AttachThreadInput(my_tid, fg_tid, True)
    u32.AttachThreadInput(my_tid, game_tid, True)
    u32.BringWindowToTop(h)
    u32.SetForegroundWindow(h)
    u32.AttachThreadInput(my_tid, fg_tid, False)
    u32.AttachThreadInput(my_tid, game_tid, False)
    time.sleep(0.6)
    print("foreground is game:", u32.GetForegroundWindow() == h)


if __name__ == "__main__":
    main()
