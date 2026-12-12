"""prop_models.py -- 列出附近所有 kind=1 实体的模型路径（*(ent+0x30)）

模型路径比 customScriptInt 通用：物品、箱子、武器都有，且能直接分类。
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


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
    out = []
    for i in range(min(cnt, 256)):
        e = ctypes.string_at(v + 0x50 + i * 64, 64)
        inst, x, y, z, hp, team, kind = struct.unpack_from("<QfffiiI", e, 0)
        name = e[0x20:0x38].split(b"\0")[0].decode("latin1")
        if kind == 1:
            out.append((inst, x, y, z, name))
    return cam, out


def model_path(inst):
    b = rd(inst + 0x30, 8)
    if not b:
        return None
    q = struct.unpack("<Q", b)[0]
    if not (0x10000 < q < 0x7FFFFFFFFFFF):
        return None
    s = rd(q, 96)
    if not s:
        return None
    return s.split(b"\0")[0].decode("latin1", "replace")


def main():
    cam, props = shm()
    if not props:
        print("没有 kind=1 实体")
        return
    props.sort(key=lambda e: math.dist((e[1], e[2], e[3]), cam))
    print("  距离    类名            模型路径")
    for inst, x, y, z, name in props[:20]:
        d = math.dist((x, y, z), cam) / 39.37
        mp = model_path(inst) or "(读不到)"
        print("  %6.1fm  %-15s %s" % (d, name, mp))


if __name__ == "__main__":
    main()
