"""read_feed.py -- dump what the feeder is publishing.

Maps %TEMP%\\skel_feed.dat read-only and prints one line per entity: whether it
got a skeleton, its shield, and the head height, which is enough to tell
coverage from garbage.
"""

import ctypes
import ctypes.wintypes as wt
import os
import struct
import tempfile

k32 = ctypes.WinDLL("kernel32", use_last_error=True)
k32.CreateFileW.restype = wt.HANDLE
k32.CreateFileW.argtypes = [wt.LPCWSTR, wt.DWORD, wt.DWORD, ctypes.c_void_p,
                            wt.DWORD, wt.DWORD, wt.HANDLE]
k32.CreateFileMappingW.restype = wt.HANDLE
k32.CreateFileMappingW.argtypes = [wt.HANDLE, ctypes.c_void_p, wt.DWORD,
                                   wt.DWORD, wt.DWORD, wt.LPCWSTR]
k32.MapViewOfFile.restype = ctypes.c_void_p
k32.MapViewOfFile.argtypes = [wt.HANDLE, wt.DWORD, wt.DWORD, wt.DWORD,
                              ctypes.c_size_t]

PATH = os.path.join(tempfile.gettempdir(), "skel_feed.dat")
NJ = 15
ENT = 204


def main():
    hf = k32.CreateFileW(PATH, 0x80000000, 0x1 | 0x2, None, 3, 0x80, None)
    if hf in (None, -1, 0xFFFFFFFFFFFFFFFF):
        print("open failed", ctypes.get_last_error())
        return
    h = k32.CreateFileMappingW(hf, None, 0x02, 0, 0, None)
    p = k32.MapViewOfFile(h, 0x0004, 0, 0, 0)
    if not p:
        print("map failed", ctypes.get_last_error())
        return
    seq, magic, ver, cnt, tick, rsv = struct.unpack("<lIIIII",
                                                    ctypes.string_at(p, 24))
    print(f"seq={seq & 1} magic=0x{magic:X} ver={ver} count={cnt}")
    good = 0
    for i in range(cnt):
        blk = ctypes.string_at(p + 24 + i * ENT, ENT)
        inst, = struct.unpack_from("<Q", blk, 0)
        pts = struct.unpack_from("<45f", blk, 8)
        rad, sh, shmax, _ = struct.unpack_from("<fiiI", blk, 188)
        has = any(abs(x) > 0.001 for x in pts)
        zs = [pts[j * 3 + 2] for j in range(NJ)]
        span = (max(zs) - min(zs)) if has else 0.0
        good += 1 if has else 0
        print(f"  0x{inst:012X} skel={str(has):5s} head_z={pts[2]:7.2f} "
              f"zspan={span:6.2f} r={rad:4.1f} shield={sh}/{shmax}")
    print(f"skeletons: {good}/{cnt}")


if __name__ == "__main__":
    main()
