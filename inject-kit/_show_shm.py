import ctypes
import struct
from ctypes import wintypes

k32 = ctypes.WinDLL("kernel32", use_last_error=True)
k32.OpenFileMappingW.restype = wintypes.HANDLE
k32.OpenFileMappingW.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.LPCWSTR]
k32.MapViewOfFile.restype = ctypes.c_void_p
k32.MapViewOfFile.argtypes = [wintypes.HANDLE, wintypes.DWORD,
                              wintypes.DWORD, wintypes.DWORD, ctypes.c_size_t]

B = chr(92)
h = k32.OpenFileMappingW(0x0004, False, "Global" + B + "mdump_shm_v47")
v = k32.MapViewOfFile(h, 0x0004, 0, 0, 0x6000)

hdr = ctypes.string_at(v, 0x50)
seq, magic, ver, cnt = struct.unpack_from("<IIII", hdr, 0)
local, = struct.unpack_from("<Q", hdr, 0x38)
print("magic=0x%X ver=%d cnt=%d local=0x%X" % (magic, ver, cnt, local))

for i in range(min(cnt, 20)):
    e = ctypes.string_at(v + 0x50 + i * 64, 64)
    inst, x, y, z, hp, team, kind = struct.unpack_from("<QfffiiI", e, 0)
    name = e[0x20:0x38].split(b"\0")[0].decode("latin1", "replace")
    print(" [%2d] inst=0x%X (%.0f,%.0f,%.0f) hp=%d team=%d kind=%d %s"
          % (i, inst, x, y, z, hp, team, kind, name))
