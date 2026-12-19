"""mdmp_parse.py -- 纯 Python 解析 minidump：模块列表 + 头信息（不需要 kd）

MDMP 格式：
  header 32 bytes: Signature('MDMP'), Version, NumberOfStreams, StreamDirectoryRva, ...
  STREAM_DIRECTORY[i] = (StreamType, DataSize, Rva)
  MINIDUMP_MODULE_LIST (type 4):
      ULONG32 NumberOfModules; (4 bytes)
      MINIDUMP_MODULE modules[]; 每个 108 字节：
        ULONG64 BaseOfImage;
        ULONG32 SizeOfImage;
        ULONG32 CheckSum;
        ULONG32 TimeDateStamp;
        RVA ModuleNameRva;  (相对流开始的偏移)
        ...
"""
import struct
import sys

path = sys.argv[1] if len(sys.argv) > 1 else r"E:\Users\MYX\AppData\Local\Temp\dmp_1723.dmp"

data = open(path, "rb").read()
print("file size:", len(data))

sig = data[:4]
version = struct.unpack_from("<I", data, 4)[0]
nstreams = struct.unpack_from("<I", data, 8)[0]
streamdir = struct.unpack_from("<I", data, 12)[0]
print("signature:", sig, "version:", hex(version), "streams:", nstreams,
      "dir rva:", hex(streamdir))

streams = {}
for i in range(nstreams):
    off = streamdir + i * 12
    stype, dsize, rva = struct.unpack_from("<III", data, off)
    streams.setdefault(stype, []).append((dsize, rva))
    print("  stream type=%d size=%d rva=0x%X" % (stype, dsize, rva))

# ModuleList (type 4)
if 4 in streams:
    dsize, rva = streams[4][0]
    n = struct.unpack_from("<I", data, rva)[0]
    print("\nmodules:", n)
    mods = []
    base = rva + 4
    for i in range(n):
        o = base + i * 108
        base_of_image = struct.unpack_from("<Q", data, o)[0]
        size_of_image = struct.unpack_from("<I", data, o + 8)[0]
        modname_rva = struct.unpack_from("<I", data, o + 40)[0]
        # MINIDUMP_STRING at modname_rva: ULONG32 length (bytes), then WCHAR[]
        try:
            ln = struct.unpack_from("<I", data, modname_rva)[0]
            nm = data[modname_rva + 4:modname_rva + 4 + ln].decode("utf-16-le", "replace")
        except Exception:
            nm = "?"
        mods.append((base_of_image, size_of_image, nm))
        print("  0x%016X  size=0x%08X  %s" % (base_of_image, size_of_image, nm))

    fault = 0xFFFFF807B4852C68
    print("\n查找失败地址 0x%X 落在哪个模块：" % fault)
    for b, s, nm in mods:
        if b <= fault < b + s:
            print("  -> %s  (base 0x%X, size 0x%X, offset 0x%X)" % (nm, b, s, fault - b))
