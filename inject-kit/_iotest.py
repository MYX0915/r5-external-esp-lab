import ctypes
import struct
from ctypes import wintypes

k32 = ctypes.WinDLL("kernel32", use_last_error=True)
k32.CreateFileW.restype = wintypes.HANDLE

DEV = "\\\\.\\mdumpctl"
h = k32.CreateFileW(DEV, 0xC0000000, 0, None, 3, 0, None)
hv = int(h) if not isinstance(h, int) else h
print("handle =", hex(hv) if hv > 0 else hv)
if hv in (-1, 0xFFFFFFFFFFFFFFFF, 0xFFFFFFFF):
    print("open failed, err =", ctypes.get_last_error())
    raise SystemExit(1)

MAGIC = 0x4F49444D
IOCTL = 0x222044

# mag 0x7FF678700000 读 16 字节（游戏没开时 g_espProc 为空 -> 期望 STATUS_NOT_FOUND）
req = (struct.pack("<II", MAGIC, 1) + struct.pack("<I", 16) +
       b"\0" * (4 * 63) + struct.pack("<Q", 0x7FF678700000) + b"\0" * (8 * 63))
out = ctypes.create_string_buffer(8 + 4 * 64 + 4096)
ret = wintypes.DWORD(0)

ok = k32.DeviceIoControl(h, IOCTL, req, len(req), out, len(out),
                         ctypes.byref(ret), None)
print("DeviceIoControl ok =", bool(ok), "err =", ctypes.get_last_error(),
      "bytes =", ret.value)
if ret.value >= 8:
    m, c = struct.unpack_from("<II", out.raw, 0)
    got = struct.unpack_from("<I", out.raw, 8)[0]
    print("resp magic=0x%X count=%d got[0]=%d" % (m, c, got))
    if got:
        print("data:", out.raw[8 + 4 * 64: 8 + 4 * 64 + 16].hex())
k32.CloseHandle(h)
