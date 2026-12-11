"""arena_hunt.py -- 按 KDU 的判据在本版 build 里找「arena 槽指针」

KDU 的结论（apex_esp_repaired.c）：
    *(lp+0x170) 是「本实体在共享 Vector3 arena 里的槽地址」
    该地址只保证 4 字节对齐，判据是 (q & 0xFFF) % 12 == 0
    实测样例 0x2A0E80001F54 -> arena 0x2A0E80001000, slot 327

本探针对每个敌方实体：
    1) 读 ent 前 0x2000，收集所有 8 字节对齐的指针候选
    2) 候选过滤：0x100000000 < q < 0x800000000000 且 (q & 3) == 0
    3) 读 q 处 12 字节，检查是否为合理 Vector3
    4) 命中时再标记是否满足 arena 槽特征 (q & 0xFFF) % 12 == 0
    5) 对命中的槽隔 120ms 再读一次，看是否在变（活性）
输出按「像 arena 槽 + 是合理坐标 + 在动」排序
"""

import math
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

SPAN = 0x2000


def read(addr, n):
    b = read_batch([(addr, n)], timeout=0.8, tries=1)[0]
    return b if b and len(b) >= n else None


def qword(addr):
    b = read_batch([(addr, 8)], timeout=0.6, tries=1)[0]
    return struct.unpack("<Q", b)[0] if b and len(b) >= 8 else 0


def sane_vec(x, y, z):
    if not all(math.isfinite(v) for v in (x, y, z)):
        return False
    if abs(x) > 60000 or abs(y) > 60000 or abs(z) > 6000:
        return False
    if abs(x) < 1 and abs(y) < 1:
        return False
    return True


def entities():
    out = []
    try:
        lines = open(r"C:\ProgramData\ovl_dbg.txt", encoding="utf-8",
                     errors="replace").read().splitlines()
        s = max(i for i, l in enumerate(lines) if "shm dump" in l)
        for l in lines[s:]:
            if "kind=0" in l and "hp=" in l:
                hp = int(l.split("hp=")[1].split()[0])
                if hp > 0:
                    out.append(int(l.split("inst=0x")[1].split()[0], 16))
    except Exception:
        pass
    if not out:
        p = r"C:\ProgramData\sc_findteam.txt"
        if not os.path.exists(p) or time.time() - os.path.getmtime(p) > 180:
            import probe_bones as P
            P.send("findteam 97\r\n")
            time.sleep(6)
        try:
            for l in open(p, encoding="utf-8", errors="replace"):
                if "hp=100" in l and "inst=0x" in l:
                    out.append(int(l.split("inst=0x")[1].split()[0], 16))
        except OSError:
            pass
    return out[:3]


def main():
    ents = entities()
    if not ents:
        print("拿不到实体列表：先进靶场，再确保驱动 feed scan 有输出")
        return
    print("实体:", [hex(e) for e in ents])

    for ent in ents:
        print(f"\n=== ent 0x{ent:X} ===")
        buf = read(ent, SPAN)
        if not buf:
            print("  读不到实体结构")
            continue

        cands = []
        for off in range(0, SPAN - 8, 8):
            q = struct.unpack_from("<Q", buf, off)[0]
            if q <= 0x100000000 or q >= 0x800000000000:
                continue
            if q & 0x3:
                continue
            cands.append((off, q))
        print(f"  指针候选 {len(cands)} 个")

        hits = []
        for off, q in cands:
            b = read_batch([(q, 12)], timeout=0.4, tries=1)[0]
            if not b or len(b) < 12:
                continue
            x, y, z = struct.unpack("<3f", b)
            if not sane_vec(x, y, z):
                continue
            is_slot = ((q & 0xFFF) % 12) == 0
            hits.append((off, q, x, y, z, is_slot))

        if not hits:
            print("  没有指向合理 Vector3 的指针")
            continue

        # 二次采样判断活性
        alive = []
        for off, q, x, y, z, is_slot in hits:
            time.sleep(0.12)
            b2 = read_batch([(q, 12)], timeout=0.4, tries=1)[0]
            moved = 0.0
            cur = (x, y, z)
            if b2 and len(b2) >= 12:
                x2, y2, z2 = struct.unpack("<3f", b2)
                moved = sum(abs(a - c) for a, c in zip((x2, y2, z2), cur))
                cur = (x2, y2, z2)
            alive.append((is_slot, moved, off, q, cur))

        alive.sort(key=lambda t: (-t[0], -t[1]))
        print(f"  指向合理坐标的候选 {len(alive)} 个（arena槽优先、再按变化量）:")
        for is_slot, moved, off, q, v in alive[:12]:
            tag = "SLOT" if is_slot else "    "
            print(f"    {tag} ent+0x{off:04X} -> 0x{q:X}  "
                  f"({v[0]:9.1f},{v[1]:9.1f},{v[2]:8.1f})  变化={moved:.2f}")


if __name__ == "__main__":
    main()
