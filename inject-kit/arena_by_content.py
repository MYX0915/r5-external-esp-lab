"""arena_by_content.py -- 按内容找 arena（不依赖指针）

思路：
    KDU 说 arena 是 Vector3[16384]、12 字节步长、多实体共享。
    如果它在我们这版存在，那么某一页里应该同时出现「多个假人的坐标」，
    而且相邻实体坐标的间隔是 12 的倍数。

做法：
    1) 从 sc_findteam.txt 取 2~4 个假人的精确坐标（已确认可信）
    2) 扫描堆窗口，找三连 float 与某个假人坐标吻合（±1.5 单位）的位置
    3) 命中的页再读 4KB 分析：统计该页里 12 字节步长上还有多少个「合理坐标」
    4) 输出：命中页基址、页内偏移、该页内 12 字节步长上的合理坐标个数
"""

import math
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

CHUNK = 0x40000
OVERLAP = 0x2000
WINDOWS = [
    (0x1A0000000, 0x1B0000000),
    (0x28000000, 0x2C000000),
    (0x29000000, 0x2B000000),
]
TOL = 1.5


def dummies():
    out = []
    p = r"C:\ProgramData\sc_findteam.txt"
    if not os.path.exists(p) or time.time() - os.path.getmtime(p) > 300:
        import probe_bones as P
        P.send("findteam 97\r\n")
        time.sleep(6)
    try:
        for l in open(p, encoding="utf-8", errors="replace"):
            if "hp=100" in l and "pos=(" in l and "[pos fail]" not in l:
                body = l.split("pos=(")[1].split(")")[0]
                v = tuple(float(t) for t in body.split(","))
                if len(v) == 3 and not (abs(v[0]) < 1 and abs(v[1]) < 1):
                    out.append(v)
    except OSError:
        pass
    # 去重
    uniq = []
    for v in out:
        if all(math.dist(v, u) > 1.0 for u in uniq):
            uniq.append(v)
    return uniq[:4]


def sane(x, y, z):
    return (all(math.isfinite(q) for q in (x, y, z)) and
            abs(x) < 60000 and abs(y) < 60000 and abs(z) < 6000 and
            not (abs(x) < 1 and abs(y) < 1))


def page_report(base, target):
    b = read_batch([(base, 0x1000)], timeout=1.0, tries=1)[0]
    if not b:
        return None
    n = len(b) // 4
    f = struct.unpack("<%df" % n, b[: n * 4])
    # 12 字节步长上有多少个合理坐标
    good12 = 0
    samples = []
    for off in range(0, n - 3, 3):
        x, y, z = f[off], f[off + 1], f[off + 2]
        if sane(x, y, z):
            good12 += 1
            if len(samples) < 4:
                samples.append((off * 4, (x, y, z)))
    # 4 字节步长（对照）
    good4 = 0
    for off in range(0, n - 3):
        if sane(f[off], f[off + 1], f[off + 2]):
            good4 += 1
    return good12, good4, samples


def main():
    ds = dummies()
    if not ds:
        print("拿不到假人坐标")
        return
    print("目标坐标:", [tuple(round(x, 1) for x in d) for d in ds])

    hits = {}
    for lo, hi in WINDOWS:
        a = lo
        found_here = 0
        while a < hi:
            n = min(CHUNK, hi - a)
            if n <= 12:
                break
            b = read_batch([(a, n)], timeout=2.0, tries=1)[0]
            if b:
                nf = len(b) // 4
                f = struct.unpack("<%df" % nf, b[: nf * 4])
                for off in range(0, nf - 3):
                    x, y, z = f[off], f[off + 1], f[off + 2]
                    for d in ds:
                        if (abs(x - d[0]) < TOL and abs(y - d[1]) < TOL
                                and abs(z - d[2]) < TOL):
                            addr = a + off * 4
                            hits.setdefault(addr, []).append(d)
                            found_here += 1
            a += n - OVERLAP
        print(f"  窗口 0x{lo:X}-0x{hi:X} 命中 {found_here} 处")

    if not hits:
        print("\n没有命中：arena 可能不在这些窗口，或坐标格式不同")
        return

    print(f"\n共 {len(hits)} 个命中地址，按页聚合分析：")
    pages = {}
    for addr in list(hits)[:12]:
        base = addr & ~0xFFF
        r = page_report(base, None)
        if not r:
            continue
        good12, good4, samples = r
        pages[base] = (good12, good4, samples, addr)
        print(f"  页 0x{base:X} 命中偏移 +0x{addr & 0xFFF:03X}  "
              f"12字节步长合理坐标 {good12} 个 | 4字节步长 {good4} 个")
        for off, v in samples:
            print(f"      +0x{off:03X} ({v[0]:9.1f},{v[1]:9.1f},{v[2]:8.1f})")


if __name__ == "__main__":
    main()
