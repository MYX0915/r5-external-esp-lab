import ctypes
import struct
import time
from ctypes import wintypes

k32 = ctypes.WinDLL("kernel32", use_last_error=True)
k32.OpenFileMappingW.restype = wintypes.HANDLE
k32.MapViewOfFile.restype = ctypes.c_void_p
k32.MapViewOfFile.argtypes = [wintypes.HANDLE, wintypes.DWORD, wintypes.DWORD,
                              wintypes.DWORD, ctypes.c_size_t]

FILE_MAP_READ = 0x0004


def attach(name):
    h = k32.OpenFileMappingW(FILE_MAP_READ, False, name)
    if not h:
        return None, None
    v = k32.MapViewOfFile(h, FILE_MAP_READ, 0, 0, 0x1000)
    return h, v


h, v = attach("Global\\mdump_shm_current")
if not v:
    print("current 打不开")
else:
    magic, gen = struct.unpack("<II", ctypes.string_at(v, 8))
    print("current: magic=0x%X gen=%d" % (magic, gen))

for g in (42, 43):
    name = "Global\\mdump_shm_v%d" % g
    h2, v2 = attach(name)
    if not v2:
        print(name, "打不开")
        continue
    hdr = ctypes.string_at(v2, 0x40)
    seq0 = struct.unpack_from("<I", hdr, 0)[0]
    cnt = struct.unpack_from("<I", hdr, 8)[0] if len(hdr) >= 12 else 0
    time.sleep(0.15)
    seq1 = struct.unpack_from("<I", ctypes.string_at(v2, 4), 0)[0]
    print("%s: seq %d -> %d (%s)" % (name, seq0, seq1,
                                     "在动" if seq1 != seq0 else "静止"))
