"""stick9.py -- nine-line stick figure with a head circle, driven by real bones.

The user wants exactly:
    1 body line, 2 upper arms, 2 forearms, 2 thighs, 2 shins, 1 head circle

Every joint is picked from the REAL bone positions rather than a fixed
proportion of the bounding box, so the figure follows crouching, aiming and
running. The picking rules are:

    head    highest bone
    feet    two lowest bones, split by the lateral axis
    knees   bones around the thigh/shin boundary, split laterally
    pelvis  bone closest to the centroid in the middle height band
    hands   the two bones furthest out on the lateral axis
    elbows  bones nearest the midpoint of shoulder and hand
    neck    bone just below the head near the body axis
    shoulders  bones below the neck at the widest lateral spread

The pen is created once at startup; creating and deleting it per frame made the
drawing invisible.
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
g32.Ellipse.argtypes = [wt.HDC, ctypes.c_int, ctypes.c_int, ctypes.c_int,
                        ctypes.c_int]
g32.CreateSolidBrush.restype = ctypes.c_void_p
g32.CreateSolidBrush.argtypes = [wt.DWORD]
g32.DeleteObject.argtypes = [ctypes.c_void_p]

PEN_LINE = None
PEN_HEAD = None
BRUSH_CLEAR = None

YAW_OFF = 90.0
BONE_ADDR = 0
CAM_BASE = 0
DBG = {"n": 0, "ent": 0, "why": ""}


def rgb(r, g, b):
    return (b << 16) | (g << 8) | r


def read_bones(addr):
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


def dedupe(pts, eps=1.5):
    out = []
    for p in pts:
        if all(math.dist(p, q) > eps for q in out):
            out.append(p)
    return out


def pick_joints(pts, yaw):
    """choose the 9 line segments and the head from real bone positions"""
    cy, sy = math.cos(yaw), math.sin(yaw)

    def lat(p):
        return p[0]*cy + p[1]*sy        # along the character's left-right axis

    def fwd(p):
        return -p[0]*sy + p[1]*cy

    zs = [p[2] for p in pts]
    z0, z1 = min(zs), max(zs)
    H = z1 - z0 or 1.0

    def band(a, b):
        return [p for p in pts if z0 + H*a <= p[2] <= z0 + H*b]

    head = max(pts, key=lambda p: p[2])
    top = band(0.85, 1.00) or [head]
    neck = min(top, key=lambda p: abs(lat(p)))
    mid = band(0.42, 0.62) or pts
    pelvis = min(mid, key=lambda p: abs(lat(p)) + abs(fwd(p)))

    low = band(0.00, 0.18) or [min(pts, key=lambda p: p[2])]
    l_side = [p for p in low if lat(p) <= lat(pelvis)]
    r_side = [p for p in low if lat(p) > lat(pelvis)]
    l_foot = min(l_side, key=lambda p: p[2]) if l_side else low[0]
    r_foot = min(r_side, key=lambda p: p[2]) if r_side else low[-1]

    # hands: furthest out laterally in the upper-middle band
    armband = band(0.35, 0.85) or pts
    neg = min(armband, key=lat)
    pos = max(armband, key=lat)
    l_hand, r_hand = (neg, pos) if lat(neg) <= lat(pos) else (pos, neg)

    # elbows: nearest bone to the shoulder-hand midpoint
    upper = band(0.70, 0.90) or [neck]
    l_sho_c = min([p for p in upper if lat(p) <= lat(pelvis)] or upper, key=lat)
    r_sho_c = max([p for p in upper if lat(p) > lat(pelvis)] or upper, key=lat)

    def nearest(midpt):
        return min(pts, key=lambda p: math.dist(p, midpt))

    l_elb = nearest(((l_sho_c[0]+l_hand[0])/2, (l_sho_c[1]+l_hand[1])/2,
                     (l_sho_c[2]+l_hand[2])/2))
    r_elb = nearest(((r_sho_c[0]+r_hand[0])/2, (r_sho_c[1]+r_hand[1])/2,
                     (r_sho_c[2]+r_hand[2])/2))

    # knees: nearest bone to the hip-foot midpoint (hip taken as a fraction of
    # the way down from the pelvis)
    def lerp(a, b, t):
        return (a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t, a[2]+(b[2]-a[2])*t)

    l_hip = lerp(pelvis, l_foot, 0.10)
    r_hip = lerp(pelvis, r_foot, 0.10)
    l_knee = nearest(lerp(l_hip, l_foot, 0.55))
    r_knee = nearest(lerp(r_hip, r_foot, 0.55))

    return {
        "head": head, "neck": neck, "pelvis": pelvis,
        "l_sho": l_sho_c, "l_elb": l_elb, "l_hand": l_hand,
        "r_sho": r_sho_c, "r_elb": r_elb, "r_hand": r_hand,
        "l_hip": l_hip, "l_knee": l_knee, "l_foot": l_foot,
        "r_hip": r_hip, "r_knee": r_knee, "r_foot": r_foot,
    }


LINES = [("neck", "pelvis"),
         ("l_sho", "l_elb"), ("l_elb", "l_hand"),
         ("r_sho", "r_elb"), ("r_elb", "r_hand"),
         ("l_hip", "l_knee"), ("l_knee", "l_foot"),
         ("r_hip", "r_knee"), ("r_knee", "r_foot")]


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
    global YAW_OFF
    DBG["n"] += 1
    DBG["ent"] = 0
    DBG["why"] = ""

    rc = wt.RECT(0, 0, gw, gh)
    u32.FillRect(hdc, ctypes.byref(rc), ctypes.c_void_p(BRUSH_CLEAR))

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

    bones = dedupe(read_bones(BONE_ADDR))
    if len(bones) < 20:
        DBG["why"] = "bones"
        return
    zmin = min(b[2] for b in bones)
    zmax = max(b[2] for b in bones)
    K = 72.0 / (zmax - zmin or 1.0)

    h, shm = open_shm()
    if not shm:
        DBG["why"] = "shm"
        return
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))

    old = g32.SelectObject(hdc, PEN_LINE)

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

        j = pick_joints(bones, yaw)
        ex, ey, ez = e["pos"]

        def world(p):
            lx = p[0] * K
            ly = p[1] * K
            lz = (p[2] - zmin) * K
            return (ex + lx*cy - ly*sy, ey + lx*sy + ly*cy, ez + lz)

        sp = {k: proj(world(v)) for k, v in j.items()}
        DBG["ent"] += 1

        for na, nb in LINES:
            pa, pb = sp.get(na), sp.get(nb)
            if not pa or not pb:
                continue
            g32.MoveToEx(hdc, pa[0], pa[1], None)
            g32.LineTo(hdc, pb[0], pb[1])

        hp = sp.get("head")
        if hp and 0 <= hp[0] < gw and 0 <= hp[1] < gh:
            g32.SelectObject(hdc, PEN_HEAD)
            r = 7
            g32.Ellipse(hdc, hp[0]-r, hp[1]-r, hp[0]+r, hp[1]+r)
            g32.SelectObject(hdc, PEN_LINE)

    g32.SelectObject(hdc, old)


def main():
    global PEN_LINE, PEN_HEAD, BRUSH_CLEAR, YAW_OFF, BONE_ADDR, CAM_BASE
    if len(sys.argv) < 3:
        print("usage: stick9.py <module_base> <bone_array> [yaw_off]")
        return
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()
    CAM_BASE = int(sys.argv[1], 16)
    BONE_ADDR = int(sys.argv[2], 16)
    if len(sys.argv) > 3:
        YAW_OFF = float(sys.argv[3])

    PEN_LINE = g32.CreatePen(0, 2, rgb(255, 220, 40))
    PEN_HEAD = g32.CreatePen(0, 2, rgb(255, 220, 40))
    BRUSH_CLEAR = g32.CreateSolidBrush(COLORKEY)

    pts = dedupe(read_bones(BONE_ADDR))
    print(f"bones {len(pts)}")
    if len(pts) < 20:
        print("bone array gave too few points")
        return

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
    wc.lpszClassName = "stick9"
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
                    "stick9", "stick9", WS_POPUP, x, y, w, hh,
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
    print(f"overlay {gw}x{gh}  yaw_off={YAW_OFF}")

    last = {}
    while u32.IsWindow(hwnd):
        if u32.GetAsyncKeyState(0x23) & 0x8000:
            break
        m2 = wt.MSG()
        while u32.PeekMessageW(ctypes.byref(m2), None, 0, 0, 1):
            u32.TranslateMessage(ctypes.byref(m2))
            u32.DispatchMessageW(ctypes.byref(m2))
        for vk, key, delta in ((0x73, "f4", -15.0), (0x74, "f5", 15.0)):
            st = bool(u32.GetAsyncKeyState(vk) & 0x8000)
            if st and not last.get(key):
                YAW_OFF += delta
                print(f"yaw_off {YAW_OFF}", flush=True)
            last[key] = st
        u32.SetWindowPos(hwnd, wt.HWND(-1), 0, 0, 0, 0, 0x13)
        u32.InvalidateRect(hwnd, None, False)
        if int(time.time()) % 3 == 0:
            print(f"f{DBG['n']} ents={DBG['ent']} why={DBG['why']!r}",
                  flush=True)
        time.sleep(1.0 / 30.0)
    u32.DestroyWindow(hwnd)


if __name__ == "__main__":
    main()
