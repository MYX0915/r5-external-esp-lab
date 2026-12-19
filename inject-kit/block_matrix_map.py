"""block_matrix_map.py -- 列出 *(ent+0xF88) 对象里所有「3x4 矩阵」

用途：确定不同类型实体（假人 / 玩家）的世界变换在哪个偏移。
      slot_sweep 只看了 0..0x400（假设 KDU 的 0xA0 起 0x50 步长），
      但实测假人的矩阵在 +0x5F0，说明必须整块扫。

输出：每个命中的矩阵偏移、平移、以及 120ms 后是否变化。
"""

import math
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

SPAN = 0x3000
HOP = 0x1000


def rd(a, n):
    return read_batch([(a, n)], timeout=1.0, tries=1)[0]


def dummies():
    p = r"C:\ProgramData\sc_findteam.txt"
    try:
        out = []
        for l in open(p, encoding="utf-8", errors="replace"):
            if "hp=100" in l and "inst=0x" in l and "pos=(" in l and "[pos fail]" not in l:
                inst = int(l.split("inst=0x")[1].split()[0], 16)
                body = l.split("pos=(")[1].split(")")[0]
                out.append((inst, [float(t) for t in body.split(",")]))
        return out[:3]
    except OSError:
        return []


def ortho(f, off):
    for i in range(3):
        v = f[off + i * 4: off + i * 4 + 3]
        n = math.sqrt(sum(x * x for x in v))
        if not (0.85 < n < 1.15):
            return False
    r0 = f[off: off + 3]
    r1 = f[off + 4: off + 7]
    r2 = f[off + 8: off + 11]
    d01 = sum(a * b for a, b in zip(r0, r1))
    d02 = sum(a * b for a, b in zip(r0, r2))
    d12 = sum(a * b for a, b in zip(r1, r2))
    return abs(d01) < 0.25 and abs(d02) < 0.25 and abs(d12) < 0.25


def scan_block(blob):
    n = len(blob) // 4
    f = struct.unpack("<%df" % n, blob[: n * 4])
    out = []
    for off in range(0, n - 16, 4):
        if not ortho(f, off):
            continue
        t = (f[off + 3], f[off + 7], f[off + 11])
        if not all(math.isfinite(x) for x in t):
            continue
        if abs(t[0]) > 60000 or abs(t[1]) > 60000 or abs(t[2]) > 8000:
            continue
        if abs(t[0]) < 1 and abs(t[1]) < 1:
            continue
        out.append((off * 4, t))
    return out


def main():
    ents = dummies()
    if not ents:
        print("没有假人")
        return

    for ent, ref in ents:
        print(f"\n=== ent 0x{ent:X}  参考=({ref[0]:.0f},{ref[1]:.0f},{ref[2]:.0f}) ===")
        b = rd(ent + 0xF88, 8)
        if not b:
            print("  读不到 0xF88")
            continue
        ptr = struct.unpack("<Q", b)[0]
        print(f"  *(0xF88)=0x{ptr:X}")
        if not (0x10000 < ptr < 0x7FFFFFFFFFFF):
            print("  指针无效")
            continue

        found = []
        blk = rd(ptr, SPAN)
        if blk:
            for off, t in scan_block(blk):
                found.append((off, t, math.dist(t, ref)))
        if not found:
            print("  块内没有 3x4 矩阵")
            continue

        found.sort(key=lambda x: x[2])
        print(f"  找到 {len(found)} 个矩阵，按「与参考位置距离」排序：")
        for off, t, d in found[:10]:
            time.sleep(0.10)
            b2 = rd(ptr + (off & ~0xFFF), min(HOP, SPAN - (off & ~0xFFF)))
            moved = "n/a"
            if b2:
                m2 = [x for x in scan_block(b2) if x[0] + (off & ~0xFFF) == off]
                if m2:
                    t2 = m2[0][1]
                    moved = "%.2f" % sum(abs(a - c) for a, c in zip(t, t2))
            print(f"    +0x{off:04X}  ({t[0]:9.1f},{t[1]:9.1f},{t[2]:8.1f})  "
                  f"距参考 {d:7.1f}  120ms变化={moved}")


if __name__ == "__main__":
    main()
