"""loot_collect.py -- 按距离列出所有物资（用于采集 id <-> 名称）

输出最近的在最上面，方便和「我面前这个是 X」对照。
"""

import ctypes
import math
import struct
import sys
from ctypes import wintypes

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

SHM_MAXENT = 256


def rd(a, n):
    b = read_batch([(a, n)], timeout=0.8, tries=1)[0]
    return b if b and len(b) >= n else None


def shm():
    k32 = ctypes.WinDLL("kernel32", use_last_error=True)
    k32.OpenFileMappingW.restype = wintypes.HANDLE
    k32.MapViewOfFile.restype = ctypes.c_void_p
    k32.MapViewOfFile.argtypes = [wintypes.HANDLE, wintypes.DWORD, wintypes.DWORD,
                                  wintypes.DWORD, ctypes.c_size_t]
    hc = k32.OpenFileMappingW(0x0004, False, "Global\\mdump_shm_current")
    if not hc:
        return None, []
    vc = k32.MapViewOfFile(hc, 0x0004, 0, 0, 0x1000)
    if not vc:
        return None, []
    gen = struct.unpack_from("<I", ctypes.string_at(vc, 8), 4)[0]
    h = k32.OpenFileMappingW(0x0004, False, "Global\\mdump_shm_v%d" % gen)
    if not h:
        return None, []
    v = k32.MapViewOfFile(h, 0x0004, 0, 0, 0x5000)
    if not v:
        return None, []
    hdr = ctypes.string_at(v, 0x50)
    cnt = struct.unpack_from("<I", hdr, 0x0C)[0]
    cam = struct.unpack_from("<3f", hdr, 0x10)
    ents = []
    for i in range(min(cnt, SHM_MAXENT)):
        e = ctypes.string_at(v + 0x50 + i * 64, 64)
        inst, x, y, z, hp, team, kind = struct.unpack_from("<QfffiiI", e, 0)
        name = e[0x20:0x38].split(b"\0")[0].decode("latin1")
        ents.append((inst, x, y, z, hp, team, kind, name))
    return cam, ents


def main():
    cam, ents = shm()
    if cam is None:
        print("读不到 shm")
        return
    loot = [e for e in ents if e[6] == 1]
    if not loot:
        print("视野/内存里没有 prop_survival 物资")
        return

    rows = []
    for inst, x, y, z, hp, team, kind, name in loot:
        b = rd(inst + 0x15D4, 4)
        lid = struct.unpack("<i", b)[0] if b and len(b) >= 4 else -1
        d = math.dist((x, y, z), cam) / 39.37
        rows.append((d, lid, inst, x, y, z, name))
    rows.sort()

    print("相机 (%.0f, %.0f, %.0f)" % cam)
    print("  距离    id     实例地址      名字               世界坐标")
    for d, lid, inst, x, y, z, name in rows:
        nm = name
        print("  %5.1fm  %-6d 0x%-12X %-18s (%.0f, %.0f, %.0f)" %
              (d, lid, inst, nm, x, y, z))
    print("\n最近的那个 = 你正对着的物资")


if __name__ == "__main__":
    main()
