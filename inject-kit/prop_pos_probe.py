"""prop_pos_probe.py -- 探测物资实体的位置字段

物体的位置可能不在玩家用的 +0x978 / +0x7830 上。
对指定的 prop 实体逐个候选偏移读 12 字节，打印，看哪个落在相机附近。
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

CANDS = [0x978, 0x7830, 0x376C, 0x170, 0x1F78, 0x158, 0x2B20, 0x3388,
         0x3828, 0x3AA8, 0x25B8]


def rd(a, n):
    b = read_batch([(a, n)], timeout=0.8, tries=1)[0]
    return b if b and len(b) >= n else None


def shm_cam_and_props():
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
    props = []
    for i in range(min(cnt, 256)):
        e = ctypes.string_at(v + 0x50 + i * 64, 64)
        inst, x, y, z, hp, team, kind = struct.unpack_from("<QfffiiI", e, 0)
        name = e[0x20:0x38].split(b"\0")[0].decode("latin1")
        if kind == 1:
            props.append((inst, name, x, y, z))
    return cam, props


def main():
    cam, props = shm_cam_and_props()
    print("相机 (%.0f, %.0f, %.0f)" % cam)
    if not props:
        print("没有 kind=1 实体")
        return
    for inst, name, x, y, z in props:
        if not name.startswith("prop_survival"):
            continue
        print("\n=== %s 0x%X  shm 给的坐标 (%.0f,%.0f,%.0f) ===" %
              (name, inst, x, y, z))
        for off in CANDS:
            b = rd(inst + off, 12)
            if not b:
                print("  +0x%04X 读不到" % off)
                continue
            v = struct.unpack("<3f", b)
            ok = all(math.isfinite(q) and abs(q) < 60000 for q in v)
            d = math.dist(v, cam) / 39.37 if ok else -1
            tag = ""
            if ok and d < 30:
                tag = "   <== 可能就是它"
            print("  +0x%04X  (%9.1f, %9.1f, %8.1f)  距相机 %6.1fm%s" %
                  (off, v[0], v[1], v[2], d, tag))


if __name__ == "__main__":
    main()
