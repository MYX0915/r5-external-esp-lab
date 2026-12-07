"""bone_esp2.py -- live overlay that draws the ACTUAL bone skeleton.

The previous version placed joints at fixed fractions of the bone bounding box,
so the drawing never followed the character's pose. This one uses the real bone
translations: the topology (which bone connects to which) is computed once with
a minimum spanning tree, then every frame just re-reads the positions and draws
the same edges. Because the positions are real, the lines follow crouching,
aiming and every other pose.

Hotkeys: F3 detail level, F4/F5 yaw offset, F6/F7 scale, END quit
"""

import ctypes
import ctypes.wintypes as wt
import math
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)
k32 = ctypes.WinDLL("kernel32")

RVA_CAM = 0x6376390
COLORKEY = 0x00FF00FF
WM_PAINT = 0x000F
WM_ERASEBKGND = 0x0014
WS_EX_LAYERED = 0x00080000
WS_EX_TRANSPARENT = 0x00000020
WS_EX_TOPMOST = 0x00000008
WS_POPUP = 0x80000000
LWA_COLORKEY = 0x00000001
PRUNE = 10.0          # drop MST leaves shorter than this (fingers/toes)
MAX_BONES = 140

WNDPROC = ctypes.WINFUNCTYPE(ctypes.c_ssize_t, wt.HWND, ctypes.c_uint,
                             ctypes.c_uint, ctypes.c_ssize_t)


class WNDCLASS(ctypes.Structure):
    _fields_ = [("style", ctypes.c_uint), ("lpfnWndProc", WNDPROC),
                ("cbClsExtra", ctypes.c_int), ("cbWndExtra", ctypes.c_int),
                ("hInstance", wt.HINSTANCE), ("hIcon", wt.HICON),
                ("hCursor", wt.HANDLE), ("hbrBackground", wt.HBRUSH),
                ("lpszMenuName", wt.LPCWSTR), ("lpszClassName", wt.LPCWSTR)]


class PAINTSTRUCT(ctypes.Structure):
    _fields_ = [("hdc", wt.HDC), ("fErase", wt.BOOL), ("rcPaint", wt.RECT),
                ("fRestore", wt.BOOL), ("fIncUpdate", wt.BOOL),
                ("rgbReserved", ctypes.c_byte * 32)]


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
u32.InvalidateRect.argtypes = [wt.HWND, ctypes.c_void_p, wt.BOOL]
u32.IsWindow.argtypes = [wt.HWND]
u32.FillRect.argtypes = [wt.HDC, ctypes.c_void_p, ctypes.c_void_p]
u32.SetWindowPos.argtypes = [wt.HWND, wt.HWND, ctypes.c_int, ctypes.c_int,
                             ctypes.c_int, ctypes.c_int, ctypes.c_uint]
u32.PeekMessageW.argtypes = [ctypes.POINTER(wt.MSG), wt.HWND, ctypes.c_uint,
                             ctypes.c_uint, ctypes.c_uint]
u32.TranslateMessage.argtypes = [ctypes.POINTER(wt.MSG)]
u32.DispatchMessageW.argtypes = [ctypes.POINTER(wt.MSG)]
g32.CreatePen.restype = ctypes.c_void_p
g32.CreatePen.argtypes = [ctypes.c_int, ctypes.c_int, wt.DWORD]
g32.SelectObject.restype = ctypes.c_void_p
g32.SelectObject.argtypes = [wt.HDC, ctypes.c_void_p]
g32.MoveToEx.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int, ctypes.c_void_p]
g32.LineTo.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int]
g32.CreateSolidBrush.restype = ctypes.c_void_p
g32.CreateSolidBrush.argtypes = [wt.DWORD]
g32.DeleteObject.argtypes = [ctypes.c_void_p]


def rgb(r, g, b):
    return (b << 16) | (g << 8) | r


STAGE = 3
YAW_OFF = 90.0
SCALE_ADJ = 1.0
BONE_ADDR = 0
CAM_BASE = 0
EDGES = []          # (parent_index, child_index) from the MST
DBG = {"n": 0, "lines": 0, "ents": 0, "why": ""}


def read_bones(addr):
    """read the bone array, return list of (x,y,z) model-space translations"""
    blob = read_batch([(addr, 0x30 * MAX_BONES)])
    if not blob or not blob[0]:
        return []
    out = []
    for k in range(len(blob[0]) // 0x30):
        f = struct.unpack_from("<12f", blob[0], k * 0x30)
        t = (f[3], f[7], f[11])
        if all(x == x and abs(x) < 1e5 for x in t):
            out.append(t)
    return out


def build_edges(pts):
    """MST over the bone points, then prune short leaves"""
    n = len(pts)
    if n < 10:
        return []
    inf = float("inf")
    dist = [inf] * n
    par = [-1] * n
    seen = [False] * n
    # root: point closest to the centroid of the middle height band
    cz = sum(p[2] for p in pts) / n
    root = min(range(n), key=lambda i: abs(pts[i][2] - cz))
    dist[root] = 0.0
    for _ in range(n):
        u = -1
        for i in range(n):
            if not seen[i] and (u < 0 or dist[i] < dist[u]):
                u = i
        if u < 0 or dist[u] == inf:
            break
        seen[u] = True
        for v in range(n):
            if seen[v]:
                continue
            d = math.dist(pts[u], pts[v])
            if d < dist[v]:
                dist[v] = d
                par[v] = u
    kids = [[] for _ in range(n)]
    for i, p in enumerate(par):
        if p >= 0:
            kids[p].append(i)
    alive = [True] * n
    changed = True
    while changed:
        changed = False
        for i in range(n):
            if not alive[i] or i == root:
                continue
            if not any(alive[k] for k in kids[i]):
                p = par[i]
                if p >= 0 and math.dist(pts[i], pts[p]) < PRUNE:
                    alive[i] = False
                    changed = True
    return [(par[i], i) for i in range(n)
            if alive[i] and par[i] >= 0 and alive[par[i]]]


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


def client_rect(hwnd):
    r = wt.RECT()
    pt = wt.POINT(0, 0)
    u32.GetClientRect(hwnd, ctypes.byref(r))
    u32.ClientToScreen(hwnd, ctypes.byref(pt))
    return pt.x, pt.y, r.right, r.bottom


def draw_frame(hdc, gw, gh):
    global STAGE, YAW_OFF, SCALE_ADJ
    DBG["n"] += 1
    DBG["lines"] = 0
    DBG["ents"] = 0
    DBG["why"] = ""

    br = g32.CreateSolidBrush(COLORKEY)
    rc = wt.RECT(0, 0, gw, gh)
    u32.FillRect(hdc, ctypes.byref(rc), ctypes.c_void_p(br))
    g32.DeleteObject(ctypes.c_void_p(br))

    mb = read_batch([(CAM_BASE + RVA_CAM, 64)])
    if not mb or not mb[0]:
        DBG["why"] = "cam"
        return
    m = struct.unpack("<16f", mb[0])
    right = (m[0], m[4], m[8])
    up = (m[1], m[5], m[9])
    fwd = (m[2], m[6], m[10])
    cpos = (m[3], m[7], m[11])
    sc = (gw / 2.0) / math.tan(math.radians(106.1) / 2)

    bones = read_bones(BONE_ADDR)
    if len(bones) < 20:
        DBG["why"] = "bones"
        return
    minz = min(b[2] for b in bones)
    K = SCALE_ADJ * (72.0 / (max(b[2] for b in bones) - minz or 1.0))

    h, shm = open_shm()
    if not shm:
        DBG["why"] = "shm"
        return
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    pen = g32.CreatePen(0, 2, rgb(255, 220, 40))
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
        a = e.get("addr") or e.get("inst")
        if not a or not e["name"]:
            continue
        q = read_batch([(a + 0x390, 12)])
        if not q or not q[0]:
            continue
        yv = struct.unpack("<3f", q[0])[1]
        if yv != yv or abs(yv) > 1e3:
            continue
        yaw = math.radians(yv + YAW_OFF)
        cy, sy = math.cos(yaw), math.sin(yaw)
        ex, ey, ez = e["pos"]
        DBG["ents"] += 1

        pts2 = [None] * len(bones)
        for i, (bx, by, bz) in enumerate(bones):
            lx = bx * K
            ly = by * K
            lz = (bz - minz) * K
            pts2[i] = proj((ex + lx*cy - ly*sy,
                            ey + lx*sy + ly*cy,
                            ez + lz))
        for pi, ci in EDGES:
            pa, pb = pts2[pi], pts2[ci]
            if not pa or not pb:
                continue
            g32.MoveToEx(hdc, pa[0], pa[1], None)
            g32.LineTo(hdc, pb[0], pb[1])
            DBG["lines"] += 1

    g32.SelectObject(hdc, old)
    g32.DeleteObject(ctypes.c_void_p(pen))


def main():
    global STAGE, YAW_OFF, SCALE_ADJ, BONE_ADDR, CAM_BASE, EDGES
    if len(sys.argv) < 3:
        print("usage: bone_esp2.py <module_base> <bone_array>")
        return
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()
    CAM_BASE = int(sys.argv[1], 16)
    BONE_ADDR = int(sys.argv[2], 16)

    pts = read_bones(BONE_ADDR)
    if len(pts) < 20:
        print(f"bone array 0x{BONE_ADDR:X} gave only {len(pts)} points")
        return
    # dedupe before building the topology
    uniq = []
    for p in pts:
        if all(math.dist(p, q) > 1.5 for q in uniq):
            uniq.append(p)
    EDGES = build_edges(uniq)
    print(f"bones {len(pts)} unique {len(uniq)}  edges {len(EDGES)}")

    hinst = k32.GetModuleHandleW(None)
    STATE = {"gw": 0, "gh": 0}

    def wndproc(h, msg, wp, lp):
        if msg == WM_PAINT:
            ps = PAINTSTRUCT()
            hdc = u32.BeginPaint(h, ctypes.byref(ps))
            try:
                draw_frame(hdc, STATE["gw"], STATE["gh"])
            except Exception as ex:
                print("paint error:", ex, flush=True)
            finally:
                u32.EndPaint(h, ctypes.byref(ps))
            return 0
        if msg == WM_ERASEBKGND:
            return 1
        return u32.DefWindowProcW(h, msg, wp, lp)

    WP = WNDPROC(wndproc)
    wc = WNDCLASS()
    wc.lpfnWndProc = WP
    wc.hInstance = hinst
    wc.lpszClassName = "boneesp2"
    u32.RegisterClassW(ctypes.byref(wc))

    hwnd = None
    gw = gh = 0
    for _ in range(40):
        g = find_game()
        if g:
            x, y, w, hh = client_rect(g)
            if w > 100 and hh > 100:
                hwnd = u32.CreateWindowExW(
                    WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST,
                    "boneesp2", "bone esp 2", WS_POPUP, x, y, w, hh,
                    None, None, hinst, None)
                gw, gh = w, hh
                STATE["gw"], STATE["gh"] = w, hh
                break
        time.sleep(0.25)
    if not hwnd:
        print("game window not found")
        return
    u32.SetLayeredWindowAttributes(hwnd, COLORKEY, 0, LWA_COLORKEY)
    u32.ShowWindow(hwnd, 8)
    print(f"overlay {gw}x{gh}  bone=0x{BONE_ADDR:X}")
    print("F4/F5 yaw  F6/F7 scale  END quit")

    last = {}
    while u32.IsWindow(hwnd):
        if u32.GetAsyncKeyState(0x23) & 0x8000:
            break
        m2 = wt.MSG()
        while u32.PeekMessageW(ctypes.byref(m2), None, 0, 0, 1):
            u32.TranslateMessage(ctypes.byref(m2))
            u32.DispatchMessageW(ctypes.byref(m2))
        for vk, key, fn in ((0x73, "f4", lambda: -15.0),
                            (0x74, "f5", lambda: 15.0)):
            st = bool(u32.GetAsyncKeyState(vk) & 0x8000)
            if st and not last.get(key):
                YAW_OFF += fn()
                print(f"yaw {YAW_OFF}", flush=True)
            last[key] = st
        for vk, key, fn in ((0x75, "f6", lambda: 0.9),
                            (0x76, "f7", lambda: 1.1)):
            st = bool(u32.GetAsyncKeyState(vk) & 0x8000)
            if st and not last.get(key):
                SCALE_ADJ *= fn()
                print(f"scale {SCALE_ADJ:.3f}", flush=True)
            last[key] = st
        u32.SetWindowPos(hwnd, wt.HWND(-1), 0, 0, 0, 0, 0x13)
        u32.InvalidateRect(hwnd, None, False)
        if int(time.time()) % 3 == 0:
            print(f"f{DBG['n']} ents={DBG['ents']} lines={DBG['lines']} "
                  f"why={DBG['why']!r}", flush=True)
        time.sleep(1.0 / 30.0)
    u32.DestroyWindow(hwnd)


if __name__ == "__main__":
    main()
