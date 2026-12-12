"""prop_identify.py -- 探索 prop_dynamic 实体上可用于识别物品的字段

思路：
  1) 读实体前 0x2000，收集所有「像指针」的 8 字节值
  2) 逐个解引用读 64 字节，打印其中的可打印 ASCII（类名/模型名/脚本名）
  3) 同时打印几个可疑的整数偏移（customScriptInt / weaponNameIndex 等）
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

SPAN = 0x2000


def rd(a, n):
    b = read_batch([(a, n)], timeout=0.8, tries=1)[0]
    return b if b and len(b) >= n else None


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
        ents.append((inst, x, y, z, kind, name))
    return cam, ents


def ascii_runs(b, minlen=4):
    out, cur = [], bytearray()
    for ch in b:
        if 32 <= ch < 127:
            cur.append(ch)
        else:
            if len(cur) >= minlen:
                out.append(cur.decode("latin1"))
            cur = bytearray()
    if len(cur) >= minlen:
        out.append(cur.decode("latin1"))
    return out


def main():
    cam, ents = shm()
    props = [e for e in ents if e[4] == 1]
    if not props:
        print("没有 kind=1 实体")
        return
    props.sort(key=lambda e: math.dist((e[1], e[2], e[3]), cam))
    inst, x, y, z, kind, name = props[0]
    print("最近的实体 0x%X  %s  (%.0f,%.0f,%.0f)  距 %.1fm" %
          (inst, name, x, y, z, math.dist((x, y, z), cam) / 39.37))

    buf = rd(inst, SPAN)
    if not buf:
        print("读不到实体")
        return

    print("\n可疑整数字段：")
    for off in (0x15D4, 0x15E0, 0x1662, 0x1668, 0x166C, 0x478, 0x480):
        if off + 4 <= len(buf):
            print("  +0x%04X = %d (0x%X)" %
                  (off, struct.unpack_from("<i", buf, off)[0],
                   struct.unpack_from("<I", buf, off)[0]))

    print("\n指针候选解引用后的字符串（找出类名/模型名）：")
    seen = set()
    cnt = 0
    for off in range(0, SPAN - 8, 8):
        q = struct.unpack_from("<Q", buf, off)[0]
        if not (0x10000 < q < 0x7FFFFFFFFFFF) or (q & 7):
            continue
        if q in seen:
            continue
        seen.add(q)
        blk = rd(q, 64)
        if not blk:
            continue
        runs = ascii_runs(blk, 5)
        if not runs:
            continue
        for r in runs:
            if any(k in r for k in ("mp_", "loot", "prop_", "weapon", "item",
                                    "ammo", "armor", "health", "survival",
                                    "backpack", "shield", "grenade")):
                print("  +0x%04X -> 0x%X : %s" % (off, q, r))
                cnt += 1
    if cnt == 0:
        print("  （没找到含物品关键字的字符串）")


if __name__ == "__main__":
    main()
