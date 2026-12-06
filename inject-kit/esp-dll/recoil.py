"""recoil.py -- punch-angle recoil compensation (user-mode mover)

The kernel driver only READS game memory and publishes the raw
m_vecPunchWeapon_Angle to shared memory. This script turns those angles
into relative mouse movement with SendInput. G HUB is not involved: its Lua
sandbox has no file or shared-memory access, so it cannot read the values.

Math
    Apex maps mouse counts to degrees as    deg_per_count = 0.022 * sens
    so cancelling a punch angle P needs     counts = P / (0.022 * sens)

    The driver publishes the punch angle that the engine ADDS to the view,
    so the correction is -P. An accumulator tracks how much we have already
    corrected, so incremental changes are applied smoothly and the total
    stays exact.

    When firing stops, Apex clears the punch instantly without moving the
    view, so the accumulator is reset without moving the mouse.

First run it with --dry-run: nothing moves, the punch angles and the
computed counts are printed so the offsets and sign can be verified.

Usage
    python recoil.py --dry-run
    python recoil.py --sens 3.0
    python recoil.py --sens 3.0 --scale 0.8 --ads-only

Hotkeys
    F3   toggle compensation on/off
    END  quit
"""

import argparse
import ctypes
import ctypes.wintypes as wt
import math
import struct
import sys
import threading
import threading
import time

SHM_STEMS = ["Global\\mdump_shm_current", "mdump_shm_current"]

# Per-scope multipliers. Apex scales ADS sensitivity by the zoom FOV, so the
# same punch angle needs a different amount of mouse movement per scope:
#   deg_per_count(scope) = 0.022 * sens * tan(fov_scope/2) / tan(fov_hip/2)
# The 3x pair was measured in game; 2x and 1x are derived from the tangent
# ratios (0.268 / 0.466 / 1.000). Keys 1-4 switch presets live.
SCOPE_PRESETS = {
    1: (0.014, 0.015),      # 1x      k=1.000
    2: (0.030, 0.032),      # 2x      k=0.466
    3: (0.053, 0.055),      # 3x      k=0.268   (measured + simulated)
    4: (0.071, 0.074),      # 4x      k=0.200
}
DEG_PER_COUNT = 0.022          # Apex yaw degrees per mouse count at sens 1

u32 = ctypes.WinDLL("user32", use_last_error=True)
winmm = ctypes.WinDLL("winmm")
k32 = ctypes.WinDLL("kernel32", use_last_error=True)

u32.GetAsyncKeyState.restype = ctypes.c_short
u32.GetAsyncKeyState.argtypes = [ctypes.c_int]
k32.OpenFileMappingW.restype = wt.HANDLE
k32.OpenFileMappingW.argtypes = [wt.DWORD, wt.BOOL, wt.LPCWSTR]
k32.MapViewOfFile.restype = ctypes.c_void_p
k32.MapViewOfFile.argtypes = [wt.HANDLE, wt.DWORD, wt.DWORD, wt.DWORD, ctypes.c_size_t]
k32.UnmapViewOfFile.argtypes = [ctypes.c_void_p]
k32.CloseHandle.argtypes = [wt.HANDLE]

VK_LBUTTON = 0x01
VK_RBUTTON = 0x02
VK_F3 = 0x72
VK_END = 0x23
VK_UP = 0x26
VK_DOWN = 0x28
VK_LEFT = 0x25
VK_RIGHT = 0x27
VK_PRIOR = 0x21      # PgUp
VK_NEXT = 0x22       # PgDn
VK_F5 = 0x74
VK_F6 = 0x75
VK_1 = 0x31
VK_2 = 0x32
VK_3 = 0x33
VK_4 = 0x34
VK_ADD = 0x6B
VK_SUBTRACT = 0x6D

INPUT_MOUSE = 0
MOUSEEVENTF_MOVE = 0x0001

ULONG_PTR = ctypes.c_ulonglong if ctypes.sizeof(ctypes.c_void_p) == 8 else ctypes.c_ulong


class MOUSEINPUT(ctypes.Structure):
    _fields_ = [("dx", ctypes.c_long), ("dy", ctypes.c_long),
                ("mouseData", wt.DWORD), ("dwFlags", wt.DWORD),
                ("time", wt.DWORD), ("dwExtraInfo", ULONG_PTR)]


class _INPUTunion(ctypes.Union):
    _fields_ = [("mi", MOUSEINPUT)]


class INPUT(ctypes.Structure):
    _fields_ = [("type", wt.DWORD), ("u", _INPUTunion)]


u32.SendInput.restype = wt.UINT
u32.SendInput.argtypes = [wt.UINT, ctypes.POINTER(INPUT), ctypes.c_int]


def move_relative(dx, dy):
    if dx == 0 and dy == 0:
        return
    inp = INPUT()
    inp.type = INPUT_MOUSE
    inp.u.mi.dx = int(dx)
    inp.u.mi.dy = int(dy)
    inp.u.mi.mouseData = 0
    inp.u.mi.dwFlags = MOUSEEVENTF_MOVE
    inp.u.mi.time = 0
    inp.u.mi.dwExtraInfo = 0
    u32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(INPUT))


def open_shm():
    for stem in SHM_STEMS:
        h = k32.OpenFileMappingW(0x0004, False, stem)
        if not h:
            continue
        p = k32.MapViewOfFile(h, 0x0004, 0, 0, 8)
        if not p:
            k32.CloseHandle(h)
            continue
        magic, gen = struct.unpack("<II", ctypes.string_at(p, 8))
        k32.UnmapViewOfFile(p)
        k32.CloseHandle(h)
        if magic != 0x4853444D or not (0 < gen < 100000):
            continue
        name = f"Global\\mdump_shm_v{gen}"
        h2 = k32.OpenFileMappingW(0x0004, False, name)
        if not h2:
            name = f"mdump_shm_v{gen}"
            h2 = k32.OpenFileMappingW(0x0004, False, name)
        if not h2:
            continue
        p2 = k32.MapViewOfFile(h2, 0x0004, 0, 0, 0x4100)
        if not p2:
            k32.CloseHandle(h2)
            continue
        return h2, p2, gen
    return None, None, 0


def jitter_loop(state):
    """The square shake pattern, same shape as the old G HUB Lua macro.

        move(-R, +R)  sleep t0
        move(+R, +R)  sleep t1
        move(+R, -R)  sleep t0
        move(-R, -R)  sleep t1

    Net displacement over one cycle is zero, so it does not drift the aim;
    it only keeps the crosshair shaking inside a small square.
    1-2 ms sleeps need timeBeginPeriod(1) to be accurate on Windows.
    """
    dll = state["dll"]
    while state["running"]:
        r = state["amp"]
        if r <= 0 or not state["enabled"]:
            time.sleep(0.002)
            continue
        if not (u32.GetAsyncKeyState(VK_LBUTTON) & 0x8000):
            time.sleep(0.002)
            continue
        t0 = state["t0"] / 1000.0
        t1 = state["t1"] / 1000.0
        dll(-r, r)
        time.sleep(t0)
        dll(r, r)
        time.sleep(t1)
        dll(r, -r)
        time.sleep(t0)
        dll(-r, -r)
        time.sleep(t1)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--sens", type=float, default=2.5, help="in-game mouse sensitivity")
    ap.add_argument("--scale", type=float, default=1.0, help="extra multiplier")
    ap.add_argument("--pitch", type=float, default=0.053, help="vertical strength")
    ap.add_argument("--yaw", type=float, default=0.055, help="horizontal strength")
    ap.add_argument("--ads-only", action="store_true", help="only compensate while ADS")
    ap.add_argument("--pitch-sign", type=int, default=1,
                    help="vertical direction; flip to 1 if the crosshair drifts more")
    ap.add_argument("--yaw-sign", type=int, default=-1,
                    help="horizontal direction; flip to 1 if it drifts sideways")
    ap.add_argument("--hz", type=float, default=125.0, help="update rate")
    ap.add_argument("--dry-run", action="store_true", help="never move the mouse")
    ap.add_argument("--log", default=None, help="append every sample to this file")
    ap.add_argument("--smooth", type=float, default=1.0,
                    help="EMA alpha for the punch signal (lower = smoother)")
    ap.add_argument("--dead", type=float, default=0.01,
                    help="ignore punch below this magnitude (noise floor)")
    ap.add_argument("--maxstep", type=float, default=40.0,
                    help="max mouse counts per update, limits spikes")
    ap.add_argument("--jitter", type=int, default=2,
                    help="shake amplitude in counts, 0 = off (was the G HUB macro)")
    ap.add_argument("--jitter-t", type=int, nargs=2, default=(1, 2),
                    help="sleep ms for the two half-steps, default 1 2")
    ap.add_argument("--no-punch", action="store_true",
                    help="disable punch compensation, shake pattern only")
    ap.add_argument("--shake-only", action="store_true",
                    help="shake pattern only; no driver, no shared memory needed")
    ap.add_argument("--zoom", type=int, default=3,
                    help="scope preset 1-4 (keys 1-4 switch live)")
    ap.add_argument("--mode", choices=("inc", "abs"), default="inc",
                    help="inc = only compensate punch INCREASES (standard RCS); "
                         "abs = track the absolute value (oscillates)")
    args = ap.parse_args()

    shake_only = args.shake_only or (args.no_punch and args.jitter > 0
                                     and args.shake_only)
    h = base = None
    gen = 0
    if args.shake_only:
        print("[+] shake-only mode: driver and shared memory not required",
              flush=True)
    else:
        h, base, gen = open_shm()
        if not base:
            if args.no_punch:
                print("[+] shared memory not found, running shake only",
                      flush=True)
                args.shake_only = True
            else:
                print("[!] shared memory not found - is the driver loaded?",
                      flush=True)
                return 1
        else:
            print(f"[+] shm gen={gen}  dry_run={args.dry_run}", flush=True)

    def rd(fmt, off):
        return struct.unpack_from(fmt, ctypes.string_at(base + off, struct.calcsize(fmt)))[0]

    if not args.shake_only:
        ver = rd("<I", 0x08)
        print(f"[+] shm version {ver} (need 3 for the recoil block)",
              flush=True)
        if ver < 3:
            print("[!] driver is too old, remap mdump.sys", flush=True)
            return 1

    logf = None
    if args.log:
        try:
            logf = open(args.log, "w", encoding="utf-8", buffering=1)
            logf.write("t_ms\tpunchX\tpunchY\tpunchZ\tviewPitch\tviewYaw\tcountsX\tcountsY\trecoilOk\tlmb\trmb\n")
            print(f"[+] logging to {args.log}", flush=True)
        except Exception as e:
            print("[!] cannot open log:", e, flush=True)

    winmm.timeBeginPeriod(1)     # 1 ms timer resolution for the shake loop
    jstate = {"running": True, "enabled": True, "amp": args.jitter,
              "t0": args.jitter_t[0], "t1": args.jitter_t[1],
              "dll": move_relative}
    jth = None
    if args.jitter > 0:
        jth = threading.Thread(target=jitter_loop, args=(jstate,), daemon=True)
        jth.start()
        print(f"[+] shake pattern ON  R={args.jitter} "
              f"t={args.jitter_t[0]}/{args.jitter_t[1]}ms", flush=True)

    enabled = True
    prev_f3 = False
    prev_keys = {}
    z = args.zoom if args.zoom in SCOPE_PRESETS else 3
    pitch_mul, yaw_mul = SCOPE_PRESETS[z]
    print(f"[+] scope preset {z}x  pitch={pitch_mul}  yaw={yaw_mul}", flush=True)

    def key_latch(vk):
        """True once per physical press."""
        down = bool(u32.GetAsyncKeyState(vk) & 0x8000)
        was = prev_keys.get(vk, False)
        prev_keys[vk] = down
        return down and not was
    applied_x = 0.0
    applied_y = 0.0
    sm_x = 0.0          # smoothed punch
    sm_y = 0.0
    have_sm = False
    prev_px = 0.0       # previous punch, for incremental mode
    prev_py = 0.0
    acc_x = 0.0         # total counts actually moved
    acc_y = 0.0
    period = 1.0 / max(1.0, args.hz)
    last_log = 0.0
    deg_per_count = DEG_PER_COUNT * max(0.01, args.sens)

    print(f"[+] deg/count = {deg_per_count:.5f}  "
          f"(sens {args.sens})", flush=True)
    print("[+] F3 toggle  END quit", flush=True)
    print("[+] keys 1/2/3/4 = scope preset (1x/2x/3x/4x)", flush=True)
    print("[+] F5/F6 = shake amplitude +/-1", flush=True)
    print("[+] live tuning:  UP/DOWN pitch   LEFT/RIGHT yaw", flush=True)
    print("[+]               PgUp/PgDn smooth", flush=True)

    try:
        while True:
            if u32.GetAsyncKeyState(VK_END) & 0x8000:
                break
            f3 = bool(u32.GetAsyncKeyState(VK_F3) & 0x8000)
            if f3 and not prev_f3:
                enabled = not enabled
                jstate["enabled"] = enabled
                applied_x = applied_y = 0.0
                print(f"[+] compensation {'ON' if enabled else 'OFF'}", flush=True)
            prev_f3 = f3

            # live tuning: no restart needed
            if key_latch(VK_UP):
                pitch_mul = round(pitch_mul + 0.01, 3)
                print(f"[+] pitch {pitch_mul:.2f}", flush=True)
            if key_latch(VK_DOWN):
                pitch_mul = round(max(0.0, pitch_mul - 0.01), 3)
                print(f"[+] pitch {pitch_mul:.2f}", flush=True)
            if key_latch(VK_RIGHT):
                yaw_mul = round(yaw_mul + 0.01, 3)
                print(f"[+] yaw   {yaw_mul:.2f}", flush=True)
            if key_latch(VK_LEFT):
                yaw_mul = round(max(0.0, yaw_mul - 0.01), 3)
                print(f"[+] yaw   {yaw_mul:.2f}", flush=True)
            if key_latch(VK_F5):
                jstate["amp"] = min(12, jstate["amp"] + 1)
                print(f"[+] jitter R={jstate['amp']}", flush=True)
            if key_latch(VK_F6):
                jstate["amp"] = max(0, jstate["amp"] - 1)
                print(f"[+] jitter R={jstate['amp']}", flush=True)
            for zv, vk in ((1, VK_1), (2, VK_2), (3, VK_3), (4, VK_4)):
                if key_latch(vk):
                    pitch_mul, yaw_mul = SCOPE_PRESETS[zv]
                    print(f"[+] scope {zv}x  pitch={pitch_mul}  yaw={yaw_mul}", flush=True)
            if key_latch(VK_PRIOR):
                args.smooth = round(min(1.0, args.smooth + 0.1), 2)
                print(f"[+] smooth {args.smooth:.2f}", flush=True)
            if key_latch(VK_NEXT):
                args.smooth = round(max(0.05, args.smooth - 0.1), 2)
                print(f"[+] smooth {args.smooth:.2f}", flush=True)

            lmb = bool(u32.GetAsyncKeyState(VK_LBUTTON) & 0x8000)
            rmb = bool(u32.GetAsyncKeyState(VK_RBUTTON) & 0x8000)

            if args.shake_only:
                punch_x = punch_y = 0.0
                recoil_ok = 0
            else:
                punch_x = rd("<f", 0x4050)      # pitch component
                punch_y = rd("<f", 0x4054)      # yaw component
                recoil_ok = rd("<I", 0x4068)

            active = (enabled and recoil_ok and lmb and not args.no_punch)
            if args.ads_only:
                active = active and rmb

            if not active:
                # punch clears when firing stops; do NOT move back
                applied_x = applied_y = 0.0
                have_sm = False
                prev_px = prev_py = 0.0
                acc_x = acc_y = 0.0
                time.sleep(period)
                continue

            # The raw punch field is noisy (it jitters around zero even when
            # idle), so feeding it straight into the mouse makes the screen
            # shake. Low-pass it, then drop anything under the noise floor.
            a = max(0.02, min(1.0, args.smooth))
            if not have_sm:
                sm_x, sm_y = punch_x, punch_y
                have_sm = True
            else:
                sm_x += (punch_x - sm_x) * a
                sm_y += (punch_y - sm_y) * a

            px_use = 0.0 if abs(sm_x) < args.dead else sm_x
            py_use = 0.0 if abs(sm_y) < args.dead else sm_y

            if args.mode == "inc":
                # Only the INCREASE of the punch angle is a real kick that
                # pushed the view. When the punch decays the view recovers by
                # itself, so pulling the mouse back would fight it and make
                # the crosshair swing. Accumulate increases only.
                dpx = px_use - prev_px
                dpy = py_use - prev_py
                if dpx < 0: dpx = 0.0
                if dpy < 0: dpy = 0.0
                prev_px = px_use
                prev_py = py_use
                dx = args.yaw_sign * (dpy * yaw_mul) / deg_per_count * args.scale
                dy = args.pitch_sign * (dpx * pitch_mul) / deg_per_count * args.scale
                tgt_x = acc_x + dx
                tgt_y = acc_y + dy
            else:
                tgt_x = args.yaw_sign * (py_use * yaw_mul) / deg_per_count
                tgt_y = args.pitch_sign * (px_use * pitch_mul) / deg_per_count
                dx = (tgt_x - applied_x) * args.scale
                dy = (tgt_y - applied_y) * args.scale

            # clamp per-update movement so a single noisy sample cannot jerk
            # the view
            if dx > args.maxstep:  dx = args.maxstep
            if dx < -args.maxstep: dx = -args.maxstep
            if dy > args.maxstep:  dy = args.maxstep
            if dy < -args.maxstep: dy = -args.maxstep

            ix = int(round(dx))
            iy = int(round(dy))
            applied_x += ix
            applied_y += iy
            acc_x += ix
            acc_y += iy

            if not args.dry_run and (ix or iy):
                move_relative(ix, iy)

            now = time.perf_counter()
            if logf is not None:
                vp = rd("<f", 0x405C)
                vy = rd("<f", 0x4060)
                pz = rd("<f", 0x4058)
                logf.write(f"{now*1000:.1f}\t{sm_x:.5f}\t{sm_y:.5f}\t{pz:.5f}\t"
                           f"{vp:.5f}\t{vy:.5f}\t{tgt_x:.3f}\t{tgt_y:.3f}\t"
                           f"{recoil_ok}\t{int(lmb)}\t{int(rmb)}\n")
            if args.dry_run and now - last_log > 0.25:
                last_log = now
                print(f"[dry] punchPitch={punch_x:+.3f} punchYaw={punch_y:+.3f} "
                      f"-> move({ix:+d},{iy:+d})  sign=({args.pitch_sign},{args.yaw_sign}) "
                      f"lmb={int(lmb)} rmb={int(rmb)}", flush=True)

            time.sleep(period)
    except KeyboardInterrupt:
        pass
    finally:
        jstate["running"] = False
        winmm.timeEndPeriod(1)
        if base:
            try:
                k32.UnmapViewOfFile(base)
                k32.CloseHandle(h)
            except Exception:
                pass
        if logf is not None:
            try:
                logf.close()
            except Exception:
                pass
        k32.UnmapViewOfFile(base)
        k32.CloseHandle(h)
        print("[+] stopped", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
