"""near_dump.py -- 列出相机附近（默认 15m）所有实体，含模型路径

用于确认开箱后物品是否作为独立实体生成。
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

RADIUS_M = 15.0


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
    out = []
    for i in range(min(cnt, 256)):
        e = ctypes.string_at(v + 0x50 + i * 64, 64)
        inst, x, y, z, hp, team, kind = struct.unpack_from("<QfffiiI", e, 0)
        name = e[0x20:0x38].split(b"\0")[0].decode("latin1")
        out.append((inst, x, y, z, hp, kind, name))
    return cam, out


def cstr(q, n=80):
    s = rd(q, n)
    if not s:
        return ""
    t = s.split(b"\0")[0].decode("latin1", "replace")
    return "".join(c if 32 <= ord(c) < 127 else "?" for c in t)


def main():
    cam, ents = shm()
    print("相机 (%.0f,%.0f,%.0f)  实体 %d" % (cam[0], cam[1], cam[2], len(ents)))
    rows = []
    for inst, x, y, z, hp, kind, name in ents:
        d = math.dist((x, y, z), cam) / 39.37
        if d > RADIUS_M:
            continue
        mp = rd(inst + 0x30, 8)
        path = ""
        if mp:
            p = struct.unpack("<Q", mp)[0]
            if 0x10000 < p < 0x7FFFFFFFFFFF:
                path = cstr(p, 80)
        rows.append((d, kind, hp, inst, name, path, x, y, z))
    rows.sort()
    print("\n%.0fm 内实体 %d 个：" % (RADIUS_M, len(rows)))
    for d, kind, hp, inst, name, path, x, y, z in rows:
        print("  %5.1fm kind=%d hp=%-4d 0x%-11X %-14s %s" %
              (d, kind, hp, inst, name, path or "(无模型)"))


if __name__ == "__main__":
    main()
