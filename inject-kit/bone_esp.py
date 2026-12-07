"""bone_esp.py -- live stick-figure overlay.

Everything so far has been offline: capture a frame, draw on it, save a JPEG.
This puts the same pipeline into a transparent layered window so it renders on
screen in real time, next to the existing box ESP.

Data sources:
  entity list + positions   driver shared memory (Global\\mdump_shm_vNN)
  camera matrix             game module, RVA 0x6376390, via the driver's rdm
  bone matrix array         supplied on the command line (scanmat gives it)

Hotkeys:
  F3   cycle stick-figure detail (off / spine / +arms / +legs)
  F4   yaw offset -15deg        F5   yaw offset +15deg
  F6   scale down               F7   scale up
  END  quit
"""

import ctypes
import ctypes.wintypes as wt
import math
import os
import struct
import sys
import threading
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities
import stick9 as S9

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)
k32 = ctypes.WinDLL("kernel32")

RVA_CAM = 0x6376390
COLORKEY = 0x00FF00FF

TRANSPARENT = 1
WM_PAINT = 0x000F
WM_ERASEBKGND = 0x0014
WM_DESTROY = 0x0002
WS_EX_LAYERED = 0x00080000
WS_EX_TRANSPARENT = 0x00000020
WS_EX_TOPMOST = 0x00000008
WS_POPUP = 0x80000000
LWA_COLORKEY = 0x00000001

WNDPROC = ctypes.WINFUNCTYPE(
    ctypes.c_ssize_t, wt.HWND, ctypes.c_uint, ctypes.c_uint, ctypes.c_ssize_t)


class WNDCLASS(ctypes.Structure):
    _fields_ = [("style", ctypes.c_uint), ("lpfnWndProc", WNDPROC),
                ("cbClsExtra", ctypes.c_int), ("cbWndExtra", ctypes.c_int),
                ("hInstance", wt.HINSTANCE), ("hIcon", wt.HICON),
                ("hCursor", wt.HANDLE), ("hbrBackground", wt.HBRUSH),
                ("lpszMenuName", wt.LPCWSTR), ("lpszClassName", wt.LPCWSTR)]


class PAINTSTRUCT(ctypes.Structure):
    _fields_ = [("hdc", wt.HDC), ("fErase", wt.BOOL),
                ("rcPaint", wt.RECT), ("fRestore", wt.BOOL),
                ("fIncUpdate", wt.BOOL), ("rgbReserved", ctypes.c_byte * 32)]


u32.DefWindowProcW.restype = ctypes.c_ssize_t
u32.DefWindowProcW.argtypes = [wt.HWND, ctypes.c_uint, ctypes.c_uint,
                               ctypes.c_ssize_t]
u32.CreateWindowExW.restype = wt.HWND
u32.CreateWindowExW.argtypes = [wt.DWORD, wt.LPCWSTR, wt.LPCWSTR, wt.DWORD,
                                ctypes.c_int, ctypes.c_int, ctypes.c_int,
                                ctypes.c_int, wt.HWND, wt.HMENU, wt.HINSTANCE,
                                ctypes.c_void_p]
u32.SetLayeredWindowAttributes.argtypes = [wt.HWND, wt.DWORD, ctypes.c_ubyte,
                                           wt.DWORD]
u32.BeginPaint.restype = wt.HDC
u32.BeginPaint.argtypes = [wt.HWND, ctypes.POINTER(PAINTSTRUCT)]
u32.EndPaint.argtypes = [wt.HWND, ctypes.POINTER(PAINTSTRUCT)]
u32.GetDC.restype = wt.HDC
u32.ReleaseDC.argtypes = [wt.HWND, wt.HDC]
u32.InvalidateRect.argtypes = [wt.HWND, ctypes.c_void_p, wt.BOOL]
u32.IsWindow.argtypes = [wt.HWND]
g32.CreatePen.restype = ctypes.c_void_p
g32.CreatePen.argtypes = [ctypes.c_int, ctypes.c_int, wt.DWORD]
g32.SelectObject.restype = ctypes.c_void_p
g32.SelectObject.argtypes = [wt.HDC, ctypes.c_void_p]
g32.MoveToEx.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int, ctypes.c_void_p]
g32.LineTo.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int]
u32.FillRect.argtypes = [wt.HDC, ctypes.c_void_p, ctypes.c_void_p]
u32.FillRect.restype = ctypes.c_int
g32.CreateSolidBrush.restype = ctypes.c_void_p
g32.CreateSolidBrush.argtypes = [wt.DWORD]
g32.CreateFontW.restype = ctypes.c_void_p
g32.CreateFontW.argtypes = [ctypes.c_int, ctypes.c_int, ctypes.c_int,
                            ctypes.c_int, ctypes.c_int, wt.DWORD, wt.DWORD,
                            wt.DWORD, wt.DWORD, wt.DWORD, wt.DWORD, wt.DWORD,
                            wt.DWORD, wt.LPCWSTR]


def rgb(r, g, b):
    return (b << 16) | (g << 8) | r


# joints as fractions inside the bone bounding box: (x, y, z)
JOINTS = {
    "head":   (0.50, 0.50, 0.96), "neck":   (0.50, 0.50, 0.86),
    "chest":  (0.50, 0.50, 0.74), "pelvis": (0.50, 0.50, 0.52),
    "l_sho":  (0.36, 0.50, 0.80), "r_sho":  (0.64, 0.50, 0.80),
    "l_elb":  (0.30, 0.50, 0.66), "r_elb":  (0.70, 0.50, 0.66),
    "l_hand": (0.26, 0.50, 0.52), "r_hand": (0.74, 0.50, 0.52),
    "l_hip":  (0.43, 0.50, 0.50), "r_hip":  (0.57, 0.50, 0.50),
    "l_knee": (0.42, 0.50, 0.27), "r_knee": (0.58, 0.50, 0.27),
    "l_foot": (0.41, 0.50, 0.02), "r_foot": (0.59, 0.50, 0.02),
}
LINKS = {
    1: [("head", "neck"), ("neck", "chest"), ("chest", "pelvis")],
    2: [("neck", "l_sho"), ("l_sho", "l_elb"), ("l_elb", "l_hand"),
        ("neck", "r_sho"), ("r_sho", "r_elb"), ("r_elb", "r_hand")],
    3: [("pelvis", "l_hip"), ("l_hip", "l_knee"), ("l_knee", "l_foot"),
        ("pelvis", "r_hip"), ("r_hip", "r_knee"), ("r_knee", "r_foot")],
}

STAGE = 3
YAW_OFF = 90.0
SCALE_ADJ = 1.0
BONE_ADDR = 0
CAM_BASE = 0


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


def game_client_rect(hwnd):
    r = wt.RECT()
    pt = wt.POINT(0, 0)
    u32.GetClientRect(hwnd, ctypes.byref(r))
    u32.ClientToScreen(hwnd, ctypes.byref(pt))
    return pt.x, pt.y, r.right - r.left, r.bottom - r.top


def pct(vals, q):
    v = sorted(vals)
    return v[max(0, min(len(v)-1, int(len(v)*q)))]


def load_bones(addr):
    blob = read_batch([(addr, 0x30 * 140)])
    if not blob or not blob[0]:
        return None
    ts = []
    for k in range(len(blob[0]) // 0x30):
        f = struct.unpack_from("<12f", blob[0], k * 0x30)
        t = (f[3], f[7], f[11])
        if all(x == x and abs(x) < 1e5 for x in t):
            ts.append(t)
    if len(ts) < 40:
        return None
    xs = [t[0] for t in ts]
    ys = [t[1] for t in ts]
    zs = [t[2] for t in ts]
    b = (pct(xs, 0.10), pct(xs, 0.90),
         pct(ys, 0.10), pct(ys, 0.90),
         min(zs), pct(zs, 0.98))
    return b


_DBG = {"n": 0, "lines": 0, "ents": 0, "why": ""}


def draw_frame(hdc, gw, gh):
    global STAGE, YAW_OFF, SCALE_ADJ
    _DBG["n"] += 1
    _DBG["lines"] = 0
    _DBG["ents"] = 0
    _DBG["why"] = ""
    br = g32.CreateSolidBrush(COLORKEY)
    rc = wt.RECT(0, 0, gw, gh)
    u32.FillRect(hdc, ctypes.byref(rc), ctypes.c_void_p(br))
    g32.DeleteObject(ctypes.c_void_p(br))

    if not BONE_ADDR:
        _DBG["why"] = "no bone addr"
        return
    mb = read_batch([(CAM_BASE + RVA_CAM, 64)])
    if not mb or not mb[0]:
        _DBG["why"] = "camera read failed"
        return
    m = struct.unpack("<16f", mb[0])
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    cpos = (m[3], m[7], m[11])
    sc = (gw / 2.0) / math.tan(math.radians(106.1) / 2)

    bbox = load_bones(BONE_ADDR)
    if not bbox:
        _DBG["why"] = "bone read failed"
        return
    bx0, bx1, by0, by1, bz0, bz1 = bbox
    K = (72.0 / (bz1 - bz0)) * SCALE_ADJ if (bz1 - bz0) > 1 else 1.0
    bx0 *= K; bx1 *= K; by0 *= K; by1 *= K
    bh = (bz1 - bz0) * K

    h, shm = open_shm()
    if not shm:
        _DBG["why"] = "shm failed"
        return
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    pen = g32.CreatePen(0, 3, rgb(255, 220, 40))
    old = g32.SelectObject(hdc, pen)

    def proj(p):
        rx, ry, rz = p[0]-cpos[0], p[1]-cpos[1], p[2]-cpos[2]
        vx = rx*right[0] + ry*right[1] + rz*right[2]
        vy = rx*up[0] + ry*up[1] + rz*up[2]
        vz = -(rx*fwd[0] + ry*fwd[1] + rz*fwd[2])
        if vz <= 0.1:
            return None
        a = gw/2 + (vx/vz)*sc
        b2 = gh/2 - (vy/vz)*sc
        if a != a or b2 != b2:
            return None
        return (int(a), int(b2))

    for e in ents:
        if not e["name"]:
            continue
        a = e.get("addr") or e.get("inst")
        if not a:
            continue
        q = read_batch([(a + 0x390, 12)])
        if not q or not q[0]:
            continue
        yawv = struct.unpack("<3f", q[0])[1]
        if yawv != yawv or abs(yawv) > 1e3:
            continue
        yaw = math.radians(yawv + YAW_OFF)
        cy, sy = math.cos(yaw), math.sin(yaw)
        ex, ey, ez = e["pos"]

        _DBG["ents"] += 1
        raw = S9.dedupe(S9.read_bones(BONE_ADDR))
        if len(raw) < 20:
            continue
        zmn = min(b[2] for b in raw)
        zmx = max(b[2] for b in raw)
        KK = 72.0 / (zmx - zmn or 1.0)
        jj = S9.pick_joints(raw, math.radians(yawv + YAW_OFF))
        pts = {}
        for nm, mv in jj.items():
            lx = mv[0] * KK
            ly = mv[1] * KK
            lz = (mv[2] - zmn) * KK
            pts[nm] = proj((ex + lx*cy - ly*sy,
                            ey + lx*sy + ly*cy,
                            ez + lz))
        for na, nb in S9.LINES:
            pa, pb = pts.get(na), pts.get(nb)
            if not pa or not pb:
                continue
            g32.MoveToEx(hdc, pa[0], pa[1], None)
            g32.LineTo(hdc, pb[0], pb[1])
            _DBG["lines"] += 1
        hp = pts.get("head")
        if hp:
            g32.Ellipse(hdc, hp[0]-6, hp[1]-6, hp[0]+6, hp[1]+6) 
            _DBG["lines"] += 1
    g32.SelectObject(hdc, old)


def main():
    global STAGE, YAW_OFF, SCALE_ADJ, BONE_ADDR, CAM_BASE
    if len(sys.argv) < 3:
        print("usage: bone_esp.py <module_base_hex> <bone_array_hex>")
        return
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()
    CAM_BASE = int(sys.argv[1], 16)
    BONE_ADDR = int(sys.argv[2], 16)

    hinst = k32.GetModuleHandleW(None)
    wc = WNDCLASS()
    STATE = {"gw": 0, "gh": 0}

    def wndproc(h, msg, wp, lp):
        if msg == WM_PAINT:
            ps = PAINTSTRUCT()
            hdc = u32.BeginPaint(h, ctypes.byref(ps))
            try:
                draw_frame(hdc, STATE["gw"], STATE["gh"])
            finally:
                u32.EndPaint(h, ctypes.byref(ps))
            return 0
        if msg == WM_ERASEBKGND:
            return 1
        if msg == WM_DESTROY:
            u32.PostQuitMessage(0)
            return 0
        return u32.DefWindowProcW(h, msg, wp, lp)

    WP = WNDPROC(wndproc)
    wc.lpfnWndProc = WP
    wc.hInstance = hinst
    wc.lpszClassName = "boneesp"
    u32.RegisterClassW(ctypes.byref(wc))

    gw = gh = 0
    hwnd = None
    for _ in range(40):
        g = find_game()
        if g:
            x, y, w, hgt = game_client_rect(g)
            if w > 100 and hgt > 100:
                hwnd = u32.CreateWindowExW(
                    WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST,
                    "boneesp", "bone esp", WS_POPUP, x, y, w, hgt,
                    None, None, hinst, None)
                gw, gh = w, hgt
                STATE["gw"], STATE["gh"] = w, hgt
                break
        time.sleep(0.25)
    if not hwnd:
        print("game window not found")
        return
    u32.SetLayeredWindowAttributes(hwnd, COLORKEY, 0, LWA_COLORKEY)
    u32.ShowWindow(hwnd, 8)
    print(f"bone overlay {gw}x{gh}  bone=0x{BONE_ADDR:X}")
    print("F3 stage  F4/F5 yaw -/+15  F6/F7 scale  END quit")

    last = {}
    while u32.IsWindow(hwnd):
        if u32.GetAsyncKeyState(0x23) & 0x8000:
            break
        for vk, fn in ((0x72, lambda: None), (0x73, None)):
            pass
        f3 = bool(u32.GetAsyncKeyState(0x72) & 0x8000)
        if f3 and not last.get("f3"):
            STAGE = (STAGE + 1) % 4
            print(f"stage {STAGE}")
        last["f3"] = f3
        f4 = bool(u32.GetAsyncKeyState(0x73) & 0x8000)
        if f4 and not last.get("f4"):
            YAW_OFF -= 15.0
            print(f"yaw offset {YAW_OFF}")
        last["f4"] = f4
        f5 = bool(u32.GetAsyncKeyState(0x74) & 0x8000)
        if f5 and not last.get("f5"):
            YAW_OFF += 15.0
            print(f"yaw offset {YAW_OFF}")
        last["f5"] = f5
        f6 = bool(u32.GetAsyncKeyState(0x75) & 0x8000)
        if f6 and not last.get("f6"):
            SCALE_ADJ *= 0.9
            print(f"scale {SCALE_ADJ:.3f}")
        last["f6"] = f6
        f7 = bool(u32.GetAsyncKeyState(0x76) & 0x8000)
        if f7 and not last.get("f7"):
            SCALE_ADJ *= 1.1
            print(f"scale {SCALE_ADJ:.3f}")
        last["f7"] = f7

        m = wt.MSG()
        while u32.PeekMessageW(ctypes.byref(m), None, 0, 0, 1):
            u32.TranslateMessage(ctypes.byref(m))
            u32.DispatchMessageW(ctypes.byref(m))
        u32.SetWindowPos(hwnd, wt.HWND(-1), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010)
        u32.InvalidateRect(hwnd, None, False)
        if int(time.time()) % 2 == 0:
            print(f"frame#{_DBG['n']} ents={_DBG['ents']} "
                  f"lines={_DBG['lines']} why={_DBG['why']!r}", flush=True)
        time.sleep(1.0 / 30.0)

    u32.DestroyWindow(hwnd)


if __name__ == "__main__":
    main()
