"""probe_dummie_slots.py -- 对 shm 里的 npc_dummie 检查 *(0xF88) 与各槽是否实时"""
import ctypes
import struct
import sys
import time
from ctypes import wintypes

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

k32 = ctypes.WinDLL("kernel32", use_last_error=True)
k32.OpenFileMappingW.restype = wintypes.HANDLE
k32.OpenFileMappingW.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.LPCWSTR]
k32.MapViewOfFile.restype = ctypes.c_void_p
k32.MapViewOfFile.argtypes = [wintypes.HANDLE, wintypes.DWORD,
                              wintypes.DWORD, wintypes.DWORD, ctypes.c_size_t]
B = chr(92)
h = k32.OpenFileMappingW(0x0004, False, "Global" + B + "mdump_shm_v47")
v = k32.MapViewOfFile(h, 0x0004, 0, 0, 0x1000)
base = int(v)
print("view=0x%X" % base)
hdr = ctypes.string_at(base, 0x50)
cnt = struct.unpack_from("<I", hdr, 0x0C)[0]

ents = []
block = ctypes.string_at(base + 0x50, 16 * 64)
for i in range(min(cnt, 16)):
    e = block[i * 64:(i + 1) * 64]
    inst, x, y, z, hp, team, kind = struct.unpack_from("<QfffiiI", e, 0)
    if kind == 0 and hp > 0:
        ents.append((inst, hp, x, y, z))
print("dummies:", len(ents))

for inst, hp, sx, sy, sz in ents[:3]:
    b = read_batch([(inst + 0xF88, 8)], timeout=0.4, tries=1)[0]
    p = struct.unpack("<Q", b)[0] if b else 0
    print("\nent 0x%X hp=%d shm=(%.0f,%.0f,%.0f)  *(0xF88)=0x%X"
          % (inst, hp, sx, sy, sz, p))
    if not (0x10000 < p < 0x7FFFFFFFFFFF):
        continue
    a = {}
    for sl in (0xA0, 0x140, 0x190, 0x1E0, 0x230, 0x320, 0x370, 0x3C0, 0x5F0):
        m = read_batch([(p + sl, 48)], timeout=0.4, tries=1)[0]
        if m:
            f = struct.unpack("<12f", m)
            a[sl] = (f[3], f[7], f[11])
    time.sleep(0.15)
    for sl, (x0, y0, z0) in a.items():
        m = read_batch([(p + sl, 48)], timeout=0.4, tries=1)[0]
        if not m:
            continue
        f = struct.unpack("<12f", m)
        d = abs(f[3] - x0) + abs(f[7] - y0) + abs(f[11] - z0)
        if d > 0.5:
            print("  slot 0x%X MOVING d=%.1f  (%.0f,%.0f,%.0f)"
                  % (sl, d, f[3], f[7], f[11]))
