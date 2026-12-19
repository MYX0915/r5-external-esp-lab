import io
import re

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\loot_probe.py"
s = io.open(p, encoding="utf-8").read()

start = s.find("    h = k32.OpenFileMappingW")
end = s.find("    hdr = ctypes.string_at(v, 0x50)")
assert 0 < start < end

new = '''    # current 是个小段（magic+gen），真正的实体表在 mdump_shm_v<gen>
    hc = k32.OpenFileMappingW(0x0004, False, "Global\\\\mdump_shm_current")
    if not hc:
        return []
    vc = k32.MapViewOfFile(hc, 0x0004, 0, 0, 0x1000)
    if not vc:
        return []
    gen = struct.unpack_from("<I", ctypes.string_at(vc, 8), 4)[0]
    h = k32.OpenFileMappingW(0x0004, False,
                             "Global\\\\mdump_shm_v%d" % gen)
    if not h:
        return []
    v = k32.MapViewOfFile(h, 0x0004, 0, 0, 0x5000)
    if not v:
        return []

'''
s = s[:start] + new + s[end:]
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("fixed")
