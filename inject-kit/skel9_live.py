"""skel9_live.py -- live 9-line skeleton overlay driven by each entity's own
animated bone array.

Data path (all verified this session):
    entity+0x376C                 world origin
    entity+0x390 +4               body yaw in degrees
    bone array                    per-entity heap buffer of matrix3x4, 46 real
                                  bones then identity padding; row1's XZ
                                  direction equals the entity yaw, so arrays are
                                  matched to entities by yaw
    world = origin + matrix translation        (world units, feet at z=0)

Bone indices (studiohdr name order shifted by two):
    3 hip, 4..6 spineA/B/C, 10 neckB, 11 head
    13/15/17 left shoulder/elbow/wrist      20/22/24 right
    26/27/28 left thigh/knee/ankle          29/30/31 right
    44/45 left/right ball (toe), unused for the 9 lines

Keys: F6 force rescan, F7 toggle drawing, F8 thicker/thinner, END quit.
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
from probe_bones import read_batch, send
from shm_entities import open_shm, read_entities

u32 = ctypes.WinDLL("user32", use_last_error=True)
g32 = ctypes.WinDLL("gdi32", use_last_error=True)
k32 = ctypes.WinDLL("kernel32", use_last_error=True)
k32.GetModuleHandleW.restype = wt.HMODULE
k32.GetModuleHandleW.argtypes = [wt.LPCWSTR]
k32.UnmapViewOfFile.argtypes = [ctypes.c_void_p]
k32.CloseHandle.argtypes = [wt.HANDLE]
u32.ShowWindow.argtypes = [wt.HWND, ctypes.c_int]

RVA_CAM = 0x6376390
FOV = 106.1
STEPS = 0x30
NB = 46
SCANMAT = r"C:\ProgramData\sc_scanmat.txt"
COLORKEY = 0x00000000
GREEN = 0x0000FF00

IDX = dict(hip=3, neck=10, head=11,
           l_sho=13, l_elb=15, l_wri=17,
           r_sho=20, r_elb=22, r_wri=24,
           l_thi=26, l_knee=27, l_ank=28,
           r_thi=29, r_knee=30, r_ank=31)
LINES = [("neck", "hip"),
         ("l_sho", "l_elb"), ("l_elb", "l_wri"),
         ("r_sho", "r_elb"), ("r_elb", "r_wri"),
         ("l_thi", "l_knee"), ("l_knee", "l_ank"),
         ("r_thi", "r_knee"), ("r_knee", "r_ank")]

WM_PAINT = 0x000F
WM_ERASEBKGND = 0x0014
WS_EX_LAYERED = 0x00080000
WS_EX_TRANSPARENT = 0x00000020
WS_EX_TOPMOST = 0x00000008
WS_POPUP = 0x80000000
LWA_COLORKEY = 0x00000001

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

STATE = {"arrays": {}, "gw": 0, "gh": 0, "draw": True, "width": 2,
         "frames": 0, "lines": 0, "refreshing": False}
LOCK = threading.Lock()


def module_base():
    last = None
    with open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
              errors="replace") as f:
        for line in f:
            if "feed scan" in line and "mb=0x" in line:
                last = line
    return int(last.split("mb=0x")[1].split()[0], 16)


def load_mats(addr):
    blob = read_batch([(addr, STEPS * 80)])[0]
    if not blob:
        return None
    mats = []
    for k in range(len(blob) // STEPS):
        f = struct.unpack_from("<12f", blob, k * STEPS)
        if not (0.85 < math.sqrt(f[0]**2 + f[1]**2 + f[2]**2) < 1.15):
            break
        mats.append(f)
    return mats if len(mats) >= NB else None


def yaw_of(mats):
    f = mats[11]
    if abs(f[4]) < 1e-6 and abs(f[6]) < 1e-6:
        f = mats[3]
    return math.degrees(math.atan2(f[6], f[4])) % 360.0


def is_skeleton(mats):
    t0 = (mats[0][3], mats[0][7], mats[0][11])
    if abs(t0[2]) > 2.0 or math.hypot(t0[0], t0[1]) > 3.0:
        return False
    zs = [m[11] for m in mats[:NB]]
    if not (55.0 <= max(zs) <= 72.0):
        return False
    if abs(min(zs)) > 4.0:
        return False
    return True


def scan_arrays(min_count=40, timeout=60):
    """run scanmat and mine every skeleton array out of the candidate blocks"""
    try:
        os.remove(SCANMAT)
    except OSError:
        pass
    t0 = time.time()
    send(f"scanmat {min_count}\r\n")
    txt = ""
    while time.time() - t0 < timeout:
        time.sleep(0.7)
        if os.path.exists(SCANMAT) and os.path.getmtime(SCANMAT) >= t0:
            txt = open(SCANMAT, encoding="utf-8", errors="replace").read()
            if "found=" in txt:
                break
    if "found=" not in txt:
        return {}
    cands = [int(l.split()[0].split("0x")[1], 16)
             for l in txt.splitlines() if l.startswith("cand=")]
    found = {}
    for base in cands:
        blob = read_batch([(base, STEPS * 80)])[0]
        if not blob:
            continue
        for k in range((len(blob) - STEPS * NB) // STEPS + 1):
            mats = [struct.unpack_from("<12f", blob, (k + i) * STEPS)
                    for i in range(NB)]
            if not is_skeleton(mats):
                continue
            addr = base + k * STEPS
            if addr in found:
                continue
            found[addr] = yaw_of(mats)

    # a window that starts one bone late also validates; keep the real start
    clean = {}
    for addr in sorted(found):
        dup = [a for a in clean if abs(a - addr) < STEPS * NB]
        if dup:
            continue
        clean[addr] = found[addr]
    return clean


def refresh_worker(base_needed):
    while True:
        time.sleep(2.0)
        with LOCK:
            need = base_needed()
        if not need:
            continue
        STATE["refreshing"] = True
        try:
            got = scan_arrays()
            if got:
                with LOCK:
                    STATE["arrays"] = got
                print(f"[scan] {len(got)} arrays: "
                      f"{ {hex(a): round(y, 1) for a, y in got.items()} }",
                      flush=True)
        except Exception as ex:
            print("scan error:", ex, flush=True)
        finally:
            STATE["refreshing"] = False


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


CAM = {"ok": False, "right": None, "up": None, "fwd": None, "pos": None,
       "sc": 1.0}


def read_camera(mb, gw, gh):
    blob = read_batch([(mb + RVA_CAM, 64)])[0]
    if not blob:
        return
    m = struct.unpack("<16f", blob)
    CAM["right"] = (m[0], m[4], m[8])
    CAM["up"] = (m[1], m[5], m[9])
    CAM["fwd"] = (m[2], m[6], m[10])
    CAM["pos"] = (m[3], m[7], m[11])
    CAM["sc"] = (gw / 2.0) / math.tan(math.radians(FOV) / 2)
    CAM["ok"] = True


def proj(gw, gh, p):
    if not CAM["ok"]:
        return None
    rx = p[0] - CAM["pos"][0]
    ry = p[1] - CAM["pos"][1]
    rz = p[2] - CAM["pos"][2]
    r, u, f = CAM["right"], CAM["up"], CAM["fwd"]
    vx = rx * r[0] + ry * r[1] + rz * r[2]
    vy = rx * u[0] + ry * u[1] + rz * u[2]
    vz = -(rx * f[0] + ry * f[1] + rz * f[2])
    if vz <= 1.0:
        return None
    sc = CAM["sc"]
    x = gw / 2 + vx / vz * sc
    y = gh / 2 - vy / vz * sc
    if x != x or y != y:
        return None
    return (int(x), int(y))


def read_ents():
    h, shm = open_shm()
    if not shm:
        return []
    try:
        return read_entities(shm)[2]
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))


def need_refresh():
    """an entity that should be drawn has no array within 12 degrees"""
    ents = [e for e in read_ents()
            if e["name"] and not e["name"].startswith("prop") and e["hp"] > 0]
    if not ents:
        return False
    with LOCK:
        arrays = dict(STATE["arrays"])
    yaws = []
    for e in ents:
        q = read_batch([(e["inst"] + 0x390, 12)])[0]
        if q:
            yaws.append(struct.unpack("<3f", q)[1])
    if not yaws or not arrays:
        return True
    unmatched = 0
    for y in yaws:
        best = min(abs((ay - y + 180) % 360 - 180) for ay in arrays.values())
        if best > 12:
            unmatched += 1
    return unmatched > 0


def draw_frame(hdc, mb, gw, gh):
    STATE["frames"] += 1
    rc = wt.RECT(0, 0, gw, gh)
    u32.FillRect(hdc, ctypes.byref(rc), ctypes.c_void_p(BRUSH_CLEAR))
    if not STATE["draw"]:
        return
    read_camera(mb, gw, gh)
    if not CAM["ok"]:
        return
    with LOCK:
        arrays = dict(STATE["arrays"])
    ents = read_ents()
    if not ents:
        return
    pen = PEN_LINE
    old = g32.SelectObject(hdc, pen)
    nlines = 0
    used = set()
    for e in ents:
        a = e["inst"]
        if not a or not e["name"] or e["name"].startswith("prop"):
            continue
        if e["hp"] <= 0:
            continue
        q = read_batch([(a + 0x390, 12)])[0]
        if not q:
            continue
        eyaw = struct.unpack("<3f", q)[1]
        if eyaw != eyaw or abs(eyaw) > 1e4:
            continue
        pick, bd = None, 1e9
        for addr, ay in arrays.items():
            if addr in used:
                continue
            d = abs((ay - eyaw + 180) % 360 - 180)
            if d < bd:
                bd, pick = d, addr
        if pick is None or bd > 12:
            continue
        used.add(pick)
        mats = load_mats(pick)
        if not mats:
            continue
        ox, oy, oz = e["pos"]
        sp = {}
        for k, i in IDX.items():
            f = mats[i]
            sp[k] = proj(gw, gh, (ox + f[3], oy + f[7], oz + f[11]))
        for na, nb in LINES:
            pa, pb = sp.get(na), sp.get(nb)
            if not pa or not pb:
                continue
            g32.MoveToEx(hdc, pa[0], pa[1], None)
            g32.LineTo(hdc, pb[0], pb[1])
            nlines += 1
        hp = sp.get("head")
        f = mats[IDX["head"]]
        ht = proj(gw, gh, (ox + f[3], oy + f[7], oz + f[11] + 6.0))
        if hp and ht:
            r = max(3, int(math.dist(hp, ht)))
            g32.Ellipse(hdc, hp[0] - r, hp[1] - r, hp[0] + r, hp[1] + r)
            nlines += 1
    STATE["lines"] = nlines
    g32.SelectObject(hdc, old)


def main():
    global PEN_LINE, BRUSH_CLEAR
    try:
        ctypes.WinDLL("shcore").SetProcessDpiAwareness(2)
    except Exception:
        u32.SetProcessDPIAware()

    PEN_LINE = g32.CreatePen(0, 2, GREEN)
    BRUSH_CLEAR = g32.CreateSolidBrush(COLORKEY)
    mb = module_base()
    print(f"module base 0x{mb:X}")

    print("== first scan ==")
    got = scan_arrays()
    with LOCK:
        STATE["arrays"] = got
    print(f"  {len(got)} arrays: "
          f"{ {hex(a): round(y, 1) for a, y in got.items()} }")
    if not got:
        print("  no skeleton arrays; overlay will idle and retry")

    thr = threading.Thread(target=refresh_worker, args=(need_refresh,),
                           daemon=True)
    thr.start()

    hinst = k32.GetModuleHandleW(None)

    def wndproc(h, msg, wp, lp):
        if msg == WM_PAINT:
            ps = PAINTSTRUCT()
            hdc = u32.BeginPaint(h, ctypes.byref(ps))
            try:
                draw_frame(hdc, mb, STATE["gw"], STATE["gh"])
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
    wc.lpszClassName = "skel9live"
    u32.RegisterClassW(ctypes.byref(wc))

    hwnd = None
    gw = gh = 0
    for _ in range(60):
        g = find_game()
        if g:
            x, y, w, hh = client_rect(g)
            if w > 100 and hh > 100:
                hwnd = u32.CreateWindowExW(
                    WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST,
                    "skel9live", "skel9live", WS_POPUP, x, y, w, hh,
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
    print(f"overlay {gw}x{gh}  END to quit")

    last = {}
    while u32.IsWindow(hwnd):
        if u32.GetAsyncKeyState(0x23) & 0x8000:
            break
        m2 = wt.MSG()
        while u32.PeekMessageW(ctypes.byref(m2), None, 0, 0, 1):
            u32.TranslateMessage(ctypes.byref(m2))
            u32.DispatchMessageW(ctypes.byref(m2))
        for vk, name in ((0x75, "f6"), (0x76, "f7"), (0x77, "f8")):
            st = bool(u32.GetAsyncKeyState(vk) & 0x8000)
            if st and not last.get(name):
                if name == "f6" and not STATE["refreshing"]:
                    threading.Thread(target=lambda: refresh_worker_once(),
                                     daemon=True).start()
                elif name == "f7":
                    STATE["draw"] = not STATE["draw"]
                    print(f"draw={STATE['draw']}", flush=True)
                elif name == "f8":
                    PEN_LINE = g32.CreatePen(0, 3 if STATE["width"] == 2 else 2,
                                             GREEN)
                    STATE["width"] = 3 if STATE["width"] == 2 else 2
            last[name] = st
        u32.SetWindowPos(hwnd, wt.HWND(-1), 0, 0, 0, 0, 0x13)
        u32.InvalidateRect(hwnd, None, False)
        if int(time.time()) % 5 == 0:
            print(f"f{STATE['frames']} lines={STATE['lines']} "
                  f"arrays={len(STATE['arrays'])} "
                  f"refresh={STATE['refreshing']}", flush=True)
        time.sleep(1.0 / 30.0)
    u32.DestroyWindow(hwnd)


def refresh_worker_once():
    STATE["refreshing"] = True
    try:
        got = scan_arrays()
        if got:
            with LOCK:
                STATE["arrays"] = got
            print(f"[scan] {len(got)} arrays", flush=True)
    finally:
        STATE["refreshing"] = False


if __name__ == "__main__":
    main()
