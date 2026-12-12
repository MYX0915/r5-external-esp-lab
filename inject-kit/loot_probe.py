"""loot_probe.py -- 验证物品实体上的 ID 字段

偏移表：m_customScriptInt = 0x15D4（存 SurvivalLootId，如 242=护盾电池）
        m_weaponNameIndex = 0x15E0

对每个 kind=1 实体（prop_*）读这两个字段，并打印实体名，用来判断哪个是真 ID。
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

SHM_MAXENT = 256


def rd(a, n):
    b = read_batch([(a, n)], timeout=0.8, tries=1)[0]
    return b if b and len(b) >= n else None


def shm_entities():
    import ctypes
    from ctypes import wintypes
    k32 = ctypes.WinDLL("kernel32", use_last_error=True)
    k32.OpenFileMappingW.restype = wintypes.HANDLE
    k32.MapViewOfFile.restype = ctypes.c_void_p
    k32.MapViewOfFile.argtypes = [wintypes.HANDLE, wintypes.DWORD, wintypes.DWORD,
                                  wintypes.DWORD, ctypes.c_size_t]
    # current 是个小段（magic+gen），真正的实体表在 mdump_shm_v<gen>
    hc = k32.OpenFileMappingW(0x0004, False, "Global\\mdump_shm_current")
    if not hc:
        return []
    vc = k32.MapViewOfFile(hc, 0x0004, 0, 0, 0x1000)
    if not vc:
        return []
    gen = struct.unpack_from("<I", ctypes.string_at(vc, 8), 4)[0]
    h = k32.OpenFileMappingW(0x0004, False,
                             "Global\\mdump_shm_v%d" % gen)
    if not h:
        return []
    v = k32.MapViewOfFile(h, 0x0004, 0, 0, 0x5000)
    if not v:
        return []

    hdr = ctypes.string_at(v, 0x50)
    cnt = struct.unpack_from("<I", hdr, 0x0C)[0]
    out = []
    for i in range(min(cnt, SHM_MAXENT)):
        e = ctypes.string_at(v + 0x50 + i * 64, 64)
        inst, x, y, z, hp, team, kind = struct.unpack_from("<QfffiiI", e, 0)
        name = e[0x20:0x38].split(b"\0")[0].decode("latin1")
        out.append((inst, x, y, z, hp, team, kind, name))
    return out


def main():
    ents = shm_entities()
    if not ents:
        print("读不到 shm 实体表")
        return
    loot = [e for e in ents if e[6] == 1]
    print("kind=1（物资/道具）实体 %d 个" % len(loot))
    print("  inst          name              customScriptInt  weaponNameIdx")
    seen = {}
    for inst, x, y, z, hp, team, kind, name in loot[:24]:
        b = rd(inst + 0x15D4, 8)
        if not b:
            print("  0x%-12X %-16s  读不到" % (inst, name))
            continue
        cs, wi = struct.unpack("<ii", b)
        print("  0x%-12X %-16s  %6d           %6d" %
              (inst, name, cs, wi))
        seen.setdefault((name, cs), 0)
        seen[(name, cs)] += 1
    print("\n按 (名字, customScriptInt) 汇总：")
    for (name, cs), n in sorted(seen.items(), key=lambda kv: -kv[1]):
        print("   %-16s  id=%-6d  ×%d" % (name, cs, n))


if __name__ == "__main__":
    main()
