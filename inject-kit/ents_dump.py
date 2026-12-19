"""ents_dump.py -- 打印共享内存里的全部实体（名字/种类/距离）"""

import ctypes
import math
import struct
from ctypes import wintypes

SHM_MAXENT = 256


def shm():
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
    out = []
    for i in range(min(cnt, SHM_MAXENT)):
        e = ctypes.string_at(v + 0x50 + i * 64, 64)
        inst, x, y, z, hp, team, kind = struct.unpack_from("<QfffiiI", e, 0)
        name = e[0x20:0x38].split(b"\0")[0].decode("latin1")
        out.append((inst, x, y, z, hp, team, kind, name, cam))
    return cam, out


def main():
    cam, ents = shm()
    print("实体总数 %d   相机 (%.0f, %.0f, %.0f)" % (len(ents), cam[0], cam[1], cam[2]))
    rows = []
    for inst, x, y, z, hp, team, kind, name, _ in ents:
        d = math.dist((x, y, z), cam) / 39.37
        rows.append((d, kind, name, hp, team, inst, x, y, z))
    rows.sort()
    print("  距离     kind  hp   team 名字               实例地址      坐标")
    for d, kind, name, hp, team, inst, x, y, z in rows[:30]:
        print("  %6.1fm  %-4d %-4d %-4d %-18s 0x%-12X (%.0f,%.0f,%.0f)" %
              (d, kind, hp, team, name, inst, x, y, z))


if __name__ == "__main__":
    main()
