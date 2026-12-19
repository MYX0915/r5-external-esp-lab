"""bin_inventory_probe.py -- 探测物资箱/死亡箱的内容物结构

候选入口（来自偏移表）：
    m_inventory = 0x1958
    m_contents  = 0x43C

做法：找到最近的 loot_bin / 死亡箱实体，把这两个偏移附近按 qword/int 打出来，
      凡是像指针的再解引用一层，看是不是「数组指针 + 数量」的物品列表。
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

OFFS = (0x43C, 0x1958)


def rd(a, n):
    b = read_batch([(a, n)], timeout=1.0, tries=1)[0]
    return b if b and len(b) == n else None


def shm():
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
    ents = []
    for i in range(min(cnt, 256)):
        e = ctypes.string_at(v + 0x50 + i * 64, 64)
        inst, x, y, z, hp, team, kind = struct.unpack_from("<QfffiiI", e, 0)
        name = e[0x20:0x38].split(b"\0")[0].decode("latin1")
        ents.append((inst, x, y, z, kind, hp, name))
    return cam, ents


def cstr(q, n=80):
    s = rd(q, n)
    if not s:
        return ""
    t = s.split(b"\0")[0].decode("latin1", "replace")
    return "".join(c if 32 <= ord(c) < 127 else "?" for c in t)


def model_of(inst):
    b = rd(inst + 0x30, 8)
    if not b:
        return ""
    p = struct.unpack("<Q", b)[0]
    if not (0x10000 < p < 0x7FFFFFFFFFFF):
        return ""
    return cstr(p, 80)


def dump(tag, inst, off):
    b = rd(inst + off, 0x40)
    if not b:
        print("  +0x%04X 读不到" % off)
        return
    print("  +0x%04X:" % off)
    for r in range(0, 0x40, 16):
        print("      " + " ".join("%02X" % c for c in b[r:r + 16]))
    q = struct.unpack("<8Q", b[:0x40])
    i32 = struct.unpack("<16i", b[:0x40])
    print("      qword: " + ", ".join("0x%X" % v for v in q))
    print("      int32: " + ", ".join(str(v) for v in i32))
    # 把像指针的再解一层
    for k, v in enumerate(q):
        if 0x10000 < v < 0x7FFFFFFFFFFF and (v & 7) == 0:
            sub = rd(v, 0x80)
            if not sub:
                continue
            sq = struct.unpack("<16Q", sub[:0x80])
            si = struct.unpack("<32i", sub[:0x80])
            plausible = sum(1 for x in sq if 0x10000 < x < 0x7FFFFFFFFFFF)
            print("      -> [+0x%02X] 0x%X 解引用: 指针数=%d" %
                  (off + k * 8, v, plausible))
            print("         前 8 qword: " + ", ".join("0x%X" % x for x in sq[:8]))
            print("         前 8 int32: " + ", ".join(str(x) for x in si[:8]))
            # 如果是「指针数组 + 数量」，试着解第一个元素
            for j, x in enumerate(sq[:8]):
                if 0x10000 < x < 0x7FFFFFFFFFFF and (x & 7) == 0:
                    item = rd(x, 0x40)
                    if not item:
                        continue
                    ii = struct.unpack("<16i", item[:0x40])
                    iq = struct.unpack("<8Q", item[:0x40])
                    print("         [%d] 0x%X -> int32: %s" %
                          (j, x, ", ".join(str(v2) for v2 in ii[:10])))
                    print("              qword: %s" %
                          ", ".join("0x%X" % v2 for v2 in iq[:6]))
                    break


def main():
    cam, ents = shm()
    cands = []
    for inst, x, y, z, kind, hp, name in ents:
        mp = model_of(inst)
        if not mp:
            continue
        if ("loot_bin" in mp or "pilot_medium_empty" in mp or
                "deathbox" in mp):
            d = math.dist((x, y, z), cam) / 39.37 if (x or y) else 9999
            cands.append((d, inst, mp, name))
    if not cands:
        print("附近没有物资箱/死亡箱")
        return
    cands.sort()
    for d, inst, mp, name in cands[:4]:
        print("\n=== 0x%X  %s  距 %.1fm  模型 %s ===" % (inst, name, d, mp))
        for off in OFFS:
            dump("", inst, off)


if __name__ == "__main__":
    main()
