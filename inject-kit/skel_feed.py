"""skel_feed.py -- publish real skeleton joints and armour for ovl.exe to draw.

The overlay exe is an external process, so it cannot scan the game heap. This
feeder does the memory work (read-only, through the resident driver) and
publishes, per entity, 15 world-space joints plus the shield value into a
file-backed mapping at %TEMP%\\skel_feed.dat.

Bone facts verified against this build:
  * every animated entity has its own matrix3x4 buffer: real bones first, then
    identity padding, rewritten each frame.
  * the buffer already carries the entity orientation: atan2(m[6], m[4]) of a
    bone's row1 equals the body yaw from entity+0x390, which is how a buffer is
    matched to its entity.
  * translations are world units relative to the entity origin with the feet at
    z = 0, so world = origin + translation. No yaw, no scaling.
  * joint indices are anchored to the start of the matrix run (head 12, hip 4).

Coverage note: the driver's scanmat stops after 24 candidates (mdump.c
`found < 24`) and those are mostly zero-padding blocks, so the real buffers --
which live around 0x47xxxxxx in this session -- are never reported. That is why
the range scan below exists instead of relying on scanmat.

Layout must match SKEL_* in esp-dll/ovl.cpp.
"""

import ctypes
import ctypes.wintypes as wt
import math
import os
import struct
import sys
import tempfile
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

k32 = ctypes.WinDLL("kernel32", use_last_error=True)
k32.CreateFileW.restype = wt.HANDLE
k32.CreateFileW.argtypes = [wt.LPCWSTR, wt.DWORD, wt.DWORD, ctypes.c_void_p,
                            wt.DWORD, wt.DWORD, wt.HANDLE]
k32.CreateFileMappingW.restype = wt.HANDLE
k32.CreateFileMappingW.argtypes = [wt.HANDLE, ctypes.c_void_p, wt.DWORD,
                                   wt.DWORD, wt.DWORD, wt.LPCWSTR]
k32.MapViewOfFile.restype = ctypes.c_void_p
k32.MapViewOfFile.argtypes = [wt.HANDLE, wt.DWORD, wt.DWORD, wt.DWORD,
                              ctypes.c_size_t]
k32.UnmapViewOfFile.argtypes = [ctypes.c_void_p]
k32.CloseHandle.argtypes = [wt.HANDLE]
k32.SetFilePointerEx.argtypes = [wt.HANDLE, ctypes.c_longlong,
                                 ctypes.POINTER(ctypes.c_longlong), wt.DWORD]
k32.SetEndOfFile.argtypes = [wt.HANDLE]

FEED_PATH = os.path.join(tempfile.gettempdir(), "skel_feed.dat")
MAGIC = 0x4C454B53          # 'SKEL'
VERSION = 1
MAXENT = 32
NJ = 15
ENT_SIZE = 8 + NJ * 3 * 4 + 4 + 4 + 4 + 4      # 204
HDR_SIZE = 24
TOTAL = HDR_SIZE + ENT_SIZE * MAXENT

STEPS = 0x30
NB = 46
# 增量扫描：每帧只读一个小块，游标跨帧推进，主循环不再被整段扫描阻塞。
# 之前一次扫 2MB×几十块要 3~5 秒，护甲在这几秒里是冻结的，看起来就不实时。
CHUNK = 0x40000
OVERLAP = 0x2000
CHUNKS_PER_FRAME = 1
# 骨骼缓冲所在的两段堆：低区出现过，主力在高区 0x47xxxxxx
SCAN_WINDOWS = [(0x28000000, 0x2C000000), (0x46000000, 0x4A000000)]
MATCH_TOL = 8.0            # 数组与实体的 yaw 容差（度）
CANDS = 3                  # 每具身体发布几个候选数组，渲染侧按几何打分选优
# 借用兜底默认关闭：姿态不同时借用会把别人的动作画到自己身上，反而更乱
BORROW = os.environ.get("SKEL_BORROW", "0") == "1"

# 关节顺序 -> 相对矩阵段起点的下标
JOINTS = [12, 11, 4,        # head, neck, hip
          14, 16, 18,       # left  shoulder / elbow / wrist
          21, 23, 25,       # right shoulder / elbow / wrist
          27, 28, 29,       # left  thigh / knee / ankle
          30, 31, 32]       # right thigh / knee / ankle

SHIELD_OFF = 0x18C          # m_shieldHealth / m_shieldHealthMax


def open_feed():
    hf = k32.CreateFileW(FEED_PATH, 0x80000000 | 0x40000000,
                         0x1 | 0x2, None, 4, 0x80, None)
    if hf in (None, -1, 0xFFFFFFFFFFFFFFFF):
        raise OSError("CreateFile failed", ctypes.get_last_error())
    k32.SetFilePointerEx(hf, TOTAL, None, 0)
    k32.SetEndOfFile(hf)
    h = k32.CreateFileMappingW(hf, None, 0x04, 0, TOTAL, None)
    if not h:
        raise OSError("CreateFileMapping failed", ctypes.get_last_error())
    p = k32.MapViewOfFile(h, 0x0002, 0, 0, TOTAL)
    if not p:
        raise OSError("MapViewOfFile failed", ctypes.get_last_error())
    return h, p


def is_mat(f):
    r0 = (f[0], f[1], f[2])
    r1 = (f[4], f[5], f[6])
    r2 = (f[8], f[9], f[10])
    for r in (r0, r1, r2):
        n = math.sqrt(r[0] * r[0] + r[1] * r[1] + r[2] * r[2])
        if not (0.85 < n < 1.15):
            return False
    d01 = r0[0] * r1[0] + r0[1] * r1[1] + r0[2] * r1[2]
    d02 = r0[0] * r2[0] + r0[1] * r2[1] + r0[2] * r2[2]
    d12 = r1[0] * r2[0] + r1[1] * r2[1] + r1[2] * r2[2]
    return abs(d01) < 0.2 and abs(d02) < 0.2 and abs(d12) < 0.2


def yaw_of(m, s=0):
    """body yaw baked into the buffer.

    Empirically the head bone's row1 XZ direction equals the entity yaw from
    entity+0x390 (three samples matched to 0.0 degrees), so that is what is
    used. Averaging over the torso chain sounded more robust but produced
    angles that no longer matched any entity -- the spine bones carry their own
    twist.
    """
    f = m[s + 12]
    if abs(f[4]) < 1e-6 and abs(f[6]) < 1e-6:
        f = m[s + 4]
    return math.degrees(math.atan2(f[6], f[4])) % 360.0


def fit_shift(m):
    """alignment of the joint table inside a run of matrices.

    A real skeleton has many bones spread over the body; a zero-padding block
    has every translation at the origin. That test is pose independent, unlike
    absolute heights, which break as soon as the target crouches.
    """
    n = len(m)
    spread = sum(1 for x in m if math.sqrt(x[3] * x[3] + x[7] * x[7] +
                                          x[11] * x[11]) > 3.0)
    if spread < 25:
        return None
    z = [x[11] for x in m]
    best, best_s = -1, None
    for s in range(-4, 5):
        if s + 32 >= n:
            continue
        score = 0
        if abs(z[s]) <= 3.0: score += 1
        if z[s + 12] > z[s + 11] > z[s + 4]: score += 2      # head > neck > hip
        if z[s + 27] > z[s + 28] > z[s + 29]: score += 2      # thigh > knee > ankle
        if z[s + 30] > z[s + 31] > z[s + 32]: score += 2
        span = z[s + 12] - z[s + 29]
        if 30.0 <= span <= 80.0: score += 1
        if score > best:
            best, best_s = score, s
    return best_s if best >= 6 else None


def skeleton_sane(m, s):
    """geometric self-check of one aligned skeleton.

    Joints are origin-relative with the feet at z = 0, so a real character must
    satisfy: feet near the ground, head high, and limb segments of plausible
    length. Crouching lowers the head, hence the loose upper bound; a stale or
    wrongly aligned buffer fails the ordering or the segment lengths.
    """
    if s + 32 >= len(m):
        return False
    z = [x[11] for x in m]
    head, neck, hip = z[s + 12], z[s + 11], z[s + 4]
    la, ra = z[s + 29], z[s + 32]
    if not (35.0 <= head <= 70.0):
        return False
    if not (head > neck > hip):
        return False
    if not (0.0 <= la <= 10.0 and 0.0 <= ra <= 10.0):
        return False
    if abs(la - ra) > 6.0:
        return False
    # 段长：颈-头、髋-膝、膝-踝
    def seg(a, b):
        return math.sqrt(sum((m[s + a][i] - m[s + b][i]) ** 2
                             for i in (3, 7, 11)))
    if not (3.0 <= seg(12, 11) <= 22.0):
        return False
    for th, kn, an in ((27, 28, 29), (30, 31, 32)):
        if not (12.0 <= seg(th, kn) <= 30.0):
            return False
        if not (12.0 <= seg(kn, an) <= 30.0):
            return False
    if not (z[s + 27] > z[s + 28] > z[s + 29]):
        return False
    if not (z[s + 30] > z[s + 31] > z[s + 32]):
        return False
    return True


def arrays_in_block(base, blob):
    n = len(blob) // STEPS
    mats = [struct.unpack_from("<12f", blob, i * STEPS) for i in range(n)]
    valid = [is_mat(m) for m in mats]
    out = {}
    i = 0
    while i < n:
        if not valid[i]:
            i += 1
            continue
        j = i
        while j < n and valid[j]:
            j += 1
        if j - i >= NB:
            for k in range(0, j - i - 33):
                m = mats[i + k:i + k + NB]
                s = fit_shift(m)
                if s is None or not skeleton_sane(m, s):
                    continue
                y = yaw_of(m, s)
                if y == y:
                    out[base + (i + k + s) * STEPS] = y
                break
        i = j
    return out


def scan_range(lo, hi):
    arrays = {}
    a = lo
    while a < hi:
        n = min(CHUNK, hi - a)
        if n <= OVERLAP:
            break
        blob = read_batch([(a, n)], timeout=3.0)[0]
        if blob:
            arrays.update(arrays_in_block(a, blob))
        a += n - OVERLAP
    return arrays


def scan_arrays(verbose=False):
    arrays = {}
    for lo, hi in SCAN_WINDOWS:
        got = scan_range(lo, hi)
        arrays.update(got)
        if verbose:
            print(f"  window 0x{lo:X}..0x{hi:X}: {len(got)}", flush=True)
    return arrays


class Scanner:
    """incremental window scan: a few small reads per frame, cursor kept
    across calls, so the entity/armour loop never stalls for seconds"""

    def __init__(self):
        self.win = 0
        self.addr = SCAN_WINDOWS[0][0]

    def step(self):
        got = {}
        for _ in range(CHUNKS_PER_FRAME):
            lo, hi = SCAN_WINDOWS[self.win]
            if self.addr >= hi - OVERLAP:
                self.win = (self.win + 1) % len(SCAN_WINDOWS)
                self.addr = SCAN_WINDOWS[self.win][0]
                continue
            n = min(CHUNK, hi - self.addr)
            blob = read_batch([(self.addr, n)], timeout=0.5, tries=1)[0]
            if blob:
                got.update(arrays_in_block(self.addr, blob))
            self.addr += n - OVERLAP
        return got


def publish(view, entries):
    """entries: (inst, pts_or_None, rad, shield, shield_max)"""
    buf = bytearray(struct.pack("<lIIIII", 1, MAGIC, VERSION, len(entries), 0, 0))
    for inst, pts, rad, sh, shmax in entries:
        buf += struct.pack("<Q", inst)
        if pts is None:
            buf += b"\0" * (NJ * 3 * 4)
            rad = 0.0
        else:
            buf += struct.pack("<45f", *[c for p in pts for c in p])
        buf += struct.pack("<fiiI", rad, sh, shmax, 0)
    ctypes.memmove(view, bytes(buf), len(buf))
    ctypes.c_long.from_address(view).value = 2      # even = stable snapshot


def main():
    h, view = open_feed()
    print(f"feed file {FEED_PATH} size={TOTAL}")
    arrays = {}
    matched_at = {}
    last_scan = 0.0
    loops = 0
    scanner = Scanner()
    frames = 0
    t_start = time.time()
    try:
        while True:
            loop0 = time.time()
            eh, shm = open_shm()
            if not shm:
                time.sleep(0.3)
                continue
            try:
                _, _, ents = read_entities(shm)
            finally:
                k32.UnmapViewOfFile(ctypes.c_void_p(shm))
                k32.CloseHandle(ctypes.c_void_p(eh))

            players = [e for e in ents
                       if e["name"] and not e["name"].startswith("prop")
                       and e["hp"] > 0 and e["inst"]]
            if not players:
                time.sleep(0.1)
                continue

            if frames % 40 == 0:
                print(f"hb loop={frames} players={len(players)} "
                      f"arrays={len(arrays)} addr=0x{scanner.addr:X}",
                      flush=True)

            # yaw + 护甲 + 骨骼候选全部合并成一次驱动往返：
            # 驱动每次请求最低 8~16ms（mdump.c 的 SleepMs(8) 轮询），
            # 每多一批就多一跳延迟，合并后循环频率从 17Hz 提到 40Hz 以上。
            n_pl = len(players)
            ops = [(e["inst"] + 0x390, 12) for e in players]
            ops += [(e["inst"] + SHIELD_OFF, 8) for e in players]
            arr_list = list(arrays)
            ops += [(a, STEPS * NB) for a in arr_list]
            res = read_batch(ops, timeout=0.9, tries=1)
            for i, e in enumerate(players):
                q = res[i] if i < len(res) else None
                e["yaw"] = struct.unpack("<3f", q)[1] if q and len(q) >= 12 \
                    else None
                b = res[n_pl + i] if n_pl + i < len(res) else None
                if b and len(b) >= 8:
                    e["shield"], e["shieldMax"] = struct.unpack("<ii", b)
                else:
                    e["shield"] = e["shieldMax"] = 0

            mats_of = {}
            for k, a in enumerate(arr_list):
                blob = res[2 * n_pl + k] if 2 * n_pl + k < len(res) else None
                if not blob or len(blob) < STEPS * NB:
                    arrays.pop(a, None)
                    continue
                m = [struct.unpack_from("<12f", blob, i * STEPS)
                     for i in range(NB)]
                s = fit_shift(m)
                if s is None or not skeleton_sane(m, s) or \
                        sum(1 for x in m if is_mat(x)) < NB - 6:
                    arrays.pop(a, None)
                    continue
                mats_of[a] = m

            # 增量扫描每 4 轮推进一块，把堆读取摊薄到其余轮次之外
            got = {}
            loops += 1
            if loops % 4 == 0:
                got = scanner.step()
            if got:
                new = {a: y for a, y in got.items() if a not in arrays}
                arrays.update(got)
                if new:
                    print(f"[scan] +{len(new)} arrays (pool {len(arrays)})",
                          flush=True)

            # 1:1 分配：一份数组只属于一具身体
            pairs = []
            for e in players:
                if e["yaw"] is None:
                    continue
                for a, ay in arrays.items():
                    d = abs((ay - e["yaw"] + 180) % 360 - 180)
                    if d <= MATCH_TOL:
                        pairs.append((d, id(e), e, a))
            pairs.sort(key=lambda t: t[0])
            used_e, taken_a = set(), set()
            own = {}
            for d, eid, e, a in pairs:
                if eid in used_e or a in taken_a:
                    continue
                used_e.add(eid)
                taken_a.add(a)
                own[id(e)] = a
                matched_at[a] = time.time()

            # 淘汰长期没被任何实体匹配上的数组：它们多是道具模型或旧缓冲，
            # 留着只会被 yaw 相近的实体错配
            now = time.time()
            for a in list(arrays):
                if now - matched_at.get(a, 0.0) > 15.0:
                    arrays.pop(a, None)
                    matched_at.pop(a, None)

            entries = []
            for e in players:
                # 候选数组：按 yaw 距离排序取前几个，交给渲染侧按几何打分选优。
                # 只靠 yaw 匹配在两具身体朝向接近时必然出错，而“头贴框顶、脚贴
                # 框底”这个判据是可以用已知正确的方框来验证的。
                cands = sorted(
                    ((abs((ay - (e["yaw"] or 0.0) + 180) % 360 - 180), a)
                     for a, ay in arrays.items() if a in mats_of))[:CANDS]
                if not cands:
                    entries.append((e["inst"], None, 0.0,
                                    e["shield"], e["shieldMax"]))
                    continue
                ox, oy, oz = e["pos"]
                for d, a in cands:
                    mats = mats_of[a]
                    pts = [(ox + mats[i][3], oy + mats[i][7], oz + mats[i][11])
                           for i in JOINTS]
                    headz = mats[JOINTS[0]][11]
                    topz = max(m[11] for m in mats)
                    rad = max(3.0, min(9.0, (topz - headz) or 6.0))
                    entries.append((e["inst"], pts, rad,
                                    e["shield"], e["shieldMax"]))

            publish(view, entries)
            frames += 1
            if frames % 120 == 0:
                withskel = sum(1 for x in entries if x[1])
                print(f"f{frames} ents={len(players)} skel={withskel} "
                      f"arrays={len(arrays)} "
                      f"{(frames / (time.time() - t_start)):.1f}Hz", flush=True)
            dt = time.time() - loop0
            time.sleep(max(0.0, 1.0 / 60.0 - dt))
    except KeyboardInterrupt:
        print("stop")
    finally:
        k32.UnmapViewOfFile(view)
        k32.CloseHandle(h)


if __name__ == "__main__":
    main()
