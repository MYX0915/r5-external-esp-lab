"""bin_snap.py -- 抓物资箱实体的完整内存快照，用于「有物品 vs 已清空」对比

    python bin_snap.py full     # 有物品时
    python bin_snap.py empty    # 清空后
    python bin_snap.py diff     # 对比，找出变化区域
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

SPAN = 0x4000
STEP = 0x1000
OUT = r"E:\Users\MYX\Desktop\test-game\inject-kit\bin_%s.bin"


def rd(a, n):
    b = read_batch([(a, n)], timeout=1.0, tries=1)[0]
    return b if b and len(b) == n else None


def find_bin():
    import ctypes
    from ctypes import wintypes
    k32 = ctypes.WinDLL("kernel32", use_last_error=True)
    k32.OpenFileMappingW.restype = wintypes.HANDLE
    k32.MapViewOfFile.restype = ctypes.c_void_p
    k32.MapViewOfFile.argtypes = [wintypes.HANDLE, wintypes.DWORD, wintypes.DWORD,
                                  wintypes.DWORD, ctypes.c_size_t]
    hc = k32.OpenFileMappingW(0x0004, False, "Global\\mdump_shm_current")
    vc = k32.MapViewOfFile(hc, 0x0004, 0, 0, 0x1000)
    gen = struct.unpack_from("<I", ctypes.string_at(vc, 8), 4)[0]
    h = k32.OpenFileMappingW(0x0004, False, "Global\\mdump_shm_v%d" % gen)
    v = k32.MapViewOfFile(h, 0x0004, 0, 0, 0x5000)
    hdr = ctypes.string_at(v, 0x50)
    cnt = struct.unpack_from("<I", hdr, 0x0C)[0]
    cam = struct.unpack_from("<3f", hdr, 0x10)
    best, bestD = None, 1e18
    for i in range(min(cnt, 256)):
        e = ctypes.string_at(v + 0x50 + i * 64, 64)
        inst, x, y, z, hp, team, kind = struct.unpack_from("<QfffiiI", e, 0)
        if kind != 1:
            continue
        b = rd(inst + 0x30, 8)
        path = ""
        if b:
            p = struct.unpack("<Q", b)[0]
            if 0x10000 < p < 0x7FFFFFFFFFFF:
                s = rd(p, 80)
                if s:
                    path = s.split(b"\0")[0].decode("latin1", "replace")
        if "loot_bin" not in path:
            continue
        d = math.dist((x, y, z), cam)
        if d < bestD:
            bestD, best = d, inst
    return best, bestD / 39.37


def capture(tag):
    inst, dist = find_bin()
    if not inst:
        print("附近没有 loot_bin")
        return
    print("箱子 0x%X  距 %.1fm" % (inst, dist))
    buf = bytearray()
    for off in range(0, SPAN, STEP):
        b = rd(inst + off, STEP)
        buf += b if b else b"\0" * STEP
    open(OUT % tag, "wb").write(bytes(buf))
    print("已保存 bin_%s.bin（%d 字节）" % (tag, len(buf)))


def diff():
    a = open(OUT % "full", "rb").read()
    b = open(OUT % "empty", "rb").read()
    if len(a) != len(b):
        print("两份长度不一致")
        return
    n = len(a) // 4
    fa = struct.unpack("<%df" % n, a)
    fb = struct.unpack("<%df" % n, b)
    qa = struct.unpack("<%dQ" % (len(a) // 8), a)
    qb = struct.unpack("<%dQ" % (len(b) // 8), b)

    print("变化的 4 字节区段（按偏移连续合并）：")
    runs = []
    cur = None
    for i in range(n):
        if a[i * 4:i * 4 + 4] != b[i * 4:i * 4 + 4]:
            if cur is None:
                cur = [i, i]
            else:
                cur[1] = i
        else:
            if cur is not None:
                runs.append(cur)
                cur = None
    if cur is not None:
        runs.append(cur)

    for lo, hi in runs[:20]:
        print("  +0x%04X .. +0x%04X  (%d 个 4 字节)" %
              (lo * 4, hi * 4 + 4, hi - lo + 1))
        for i in range(lo, min(hi + 1, lo + 6)):
            q = i // 2
            print("      +0x%04X  float %-14.4f -> %-14.4f   qword 0x%X -> 0x%X" %
                  (i * 4, fa[i], fb[i], qa[q], qb[q]))
    if not runs:
        print("  没有变化（可能箱子没被清空，或容器数据在别处）")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
    elif sys.argv[1] == "diff":
        diff()
    else:
        capture(sys.argv[1])
