"""shm_entities.py -- read entity instances from the driver shared memory.

Layout (must match mdump.c):
    +0x00 seq, +0x04 magic, +0x08 version, +0x0C count
    +0x10 cam[3], +0x1C ang[3], +0x28 pos[3]
    +0x50 SHM_ENT[256], 64 bytes each:
         u64 Inst, float X, float Y, float Z, int Hp, int Team,
         u32 Kind, char Name[24]
"""

import ctypes
import ctypes.wintypes as wt
import struct

k32 = ctypes.WinDLL("kernel32", use_last_error=True)
k32.OpenFileMappingW.restype = wt.HANDLE
k32.OpenFileMappingW.argtypes = [wt.DWORD, wt.BOOL, wt.LPCWSTR]
k32.MapViewOfFile.restype = ctypes.c_void_p
k32.MapViewOfFile.argtypes = [wt.HANDLE, wt.DWORD, wt.DWORD, wt.DWORD,
                              ctypes.c_size_t]
k32.UnmapViewOfFile.argtypes = [ctypes.c_void_p]
k32.CloseHandle.argtypes = [wt.HANDLE]

ENT_OFF = 0x50
ENT_SIZE = 64
MAXENT = 256


def open_shm():
    h = k32.OpenFileMappingW(0x0004, False, "Global\\mdump_shm_current")
    if not h:
        return None, None
    p = k32.MapViewOfFile(h, 0x0004, 0, 0, 8)
    if not p:
        k32.CloseHandle(h)
        return None, None
    magic, gen = struct.unpack("<II", ctypes.string_at(p, 8))
    k32.UnmapViewOfFile(p)
    if magic != 0x4853444D:
        k32.CloseHandle(h)
        return None, None
    name = f"Global\\mdump_shm_v{gen}"
    h2 = k32.OpenFileMappingW(0x0004, False, name)
    if not h2:
        k32.CloseHandle(h)
        return None, None
    p2 = k32.MapViewOfFile(h2, 0x0004, 0, 0, 0x4200)
    if not p2:
        k32.CloseHandle(h2)
        return None, None
    return h2, p2


def read_entities(base):
    buf = ctypes.string_at(base, ENT_OFF + ENT_SIZE * MAXENT)
    count = struct.unpack_from("<I", buf, 0x0C)[0]
    cam = struct.unpack_from("<fff", buf, 0x10)
    ang = struct.unpack_from("<ff", buf, 0x1C)
    out = []
    for i in range(min(count, MAXENT)):
        o = ENT_OFF + i * ENT_SIZE
        inst = struct.unpack_from("<Q", buf, o)[0]
        x, y, z = struct.unpack_from("<fff", buf, o + 8)
        hp, team = struct.unpack_from("<ii", buf, o + 20)
        kind = struct.unpack_from("<I", buf, o + 28)[0]
        nm = buf[o + 32:o + 56].split(b"\0")[0].decode("latin1", "replace")
        out.append({"inst": inst, "pos": (x, y, z), "hp": hp, "team": team,
                    "kind": kind, "name": nm})
    return cam, ang, out


def main():
    h, base = open_shm()
    if not base:
        print("shm not available")
        return
    try:
        cam, ang, ents = read_entities(base)
        print(f"cam=({cam[0]:.1f},{cam[1]:.1f},{cam[2]:.1f})  "
              f"ang=({ang[0]:.2f},{ang[1]:.2f})  ents={len(ents)}")
        for e in ents[:16]:
            print(f"  0x{e['inst']:012X}  hp={e['hp']:3d} team={e['team']:3d} "
                  f"kind={e['kind']}  {e['name']!r}  "
                  f"pos=({e['pos'][0]:.0f},{e['pos'][1]:.0f},{e['pos'][2]:.0f})")
    finally:
        k32.UnmapViewOfFile(base)
        k32.CloseHandle(h)


if __name__ == "__main__":
    main()
