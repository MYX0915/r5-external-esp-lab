"""slot_sweep.py -- 一次测完 *(ent+0xF88) 的 9 个矩阵槽

KDU 的槽位：0xA0 / 0xF0 / 0x140 / 0x190 / 0x1E0 / 0x230 / 0x280 / 0x2D0 / 0x320 / 0x370 / 0x3C0
（0x50 步长；他们覆盖层只用 0x140/0x190/0x1E0/0x230，而实测主源是 0xA0）

本脚本对每个假人：
    · 读 *(ent+0xF88) 一次
    · 每轮读 ptr+0x00..0x400（覆盖所有槽），解析每个槽的 3x4 平移
    · 统计每槽 3 秒内的变化次数与累计位移
输出：每槽一行（更新率 / 位移 / 末值），并按更新率排序
"""

import math
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

SLOT_BASE = 0xA0
SLOT_STEP = 0x50
SLOT_COUNT = 9
BLK = 0x400
SAMPLES = 60
DT = 0.05


def rd(a, n):
    return read_batch([(a, n)], timeout=0.8, tries=1)[0]


def dummies():
    p = r"C:\ProgramData\sc_findteam.txt"
    if not os.path.exists(p) or time.time() - os.path.getmtime(p) > 120:
        import probe_bones as P
        P.send("findteam 97\r\n")
        time.sleep(6)
    out = []
    try:
        for l in open(p, encoding="utf-8", errors="replace"):
            if "hp=100" in l and "inst=0x" in l and "[pos fail]" not in l:
                out.append(int(l.split("inst=0x")[1].split()[0], 16))
    except OSError:
        pass
    return out[:3]


def trans(f, off):
    if off + 12 > len(f):
        return None
    x, y, z = f[off + 3], f[off + 7], f[off + 11]
    if not all(math.isfinite(v) for v in (x, y, z)):
        return None
    if abs(x) > 40000 or abs(y) > 40000 or abs(z) > 8000:
        return None
    if abs(x) < 1 and abs(y) < 1:
        return None
    return (x, y, z)


def main():
    ents = dummies()
    if not ents:
        print("没有假人")
        return
    print("假人:", [hex(e) for e in ents])

    for ent in ents:
        b = rd(ent + 0xF88, 8)
        if not b:
            print(f"\nent 0x{ent:X}: 读不到 *(0xF88)")
            continue
        ptr = struct.unpack("<Q", b)[0]
        print(f"\n=== ent 0x{ent:X}  *(0xF88)=0x{ptr:X} ===")
        if not (0x10000 < ptr < 0x7FFFFFFFFFFF):
            print("  指针无效")
            continue

        prev = {i: None for i in range(SLOT_COUNT)}
        ch = {i: 0 for i in range(SLOT_COUNT)}
        mv = {i: 0.0 for i in range(SLOT_COUNT)}
        last = {i: None for i in range(SLOT_COUNT)}
        n = 0
        t0 = time.time()
        for _ in range(SAMPLES):
            blk = rd(ptr, BLK)
            if not blk:
                continue
            n += 1
            f = struct.unpack("<%df" % (len(blk) // 4),
                              blk[: (len(blk) // 4) * 4])
            for i in range(SLOT_COUNT):
                t = trans(f, SLOT_BASE + i * SLOT_STEP)
                if t is None:
                    continue
                if prev[i] is not None:
                    d = sum(abs(a - bb) for a, bb in zip(t, prev[i]))
                    if d > 0.02:
                        ch[i] += 1
                        mv[i] += d
                prev[i] = t
                last[i] = t
            time.sleep(DT)
        dur = time.time() - t0
        if n == 0:
            print("  块读不到")
            continue
        print(f"  采样 {n} 轮 / {dur:.1f}s ({n/dur:.0f}Hz)")

        rows = []
        for i in range(SLOT_COUNT):
            if last[i] is None:
                continue
            off = SLOT_BASE + i * SLOT_STEP
            hz = ch[i] / dur
            rows.append((hz, mv[i], off, last[i]))
        rows.sort(reverse=True)
        print(f"  {'槽位':>8} {'更新(Hz)':>9} {'位移':>9}   末值")
        for hz, travel, off, v in rows:
            print(f"  +0x{off:04X}  {hz:8.1f}  {travel:8.1f}   "
                  f"({v[0]:9.1f},{v[1]:9.1f},{v[2]:8.1f})")
        if not rows:
            print("  所有槽都没有合理平移")


if __name__ == "__main__":
    main()
