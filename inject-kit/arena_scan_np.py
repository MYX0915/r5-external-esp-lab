"""arena_scan_np.py -- 向量化版：按内容在堆里找 arena

比 arena_by_content.py 快两个数量级：整块 frombuffer 成 float32 数组，
用切片比较代替逐点循环。

输出：
    命中地址（三连 float 与假人坐标吻合 ±1.5）
    以及命中页里「12 字节步长合理坐标」的个数（arena 特征）
"""

import math
import os
import struct
import sys
import time

import numpy as np

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

CHUNK = 0x200000          # 2 MB
OVERLAP = 0x1000
WINDOWS = [
    (0x28000000, 0x2C000000),      # 64 MB（我们骨骼扫描窗口）
    (0x1A0000000, 0x1A8000000),    # 128 MB（实体堆附近）
    (0x29000000, 0x2B000000),      # 32 MB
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
    uniq = []
    for v in out:
        if all(math.dist(v, u) > 1.0 for u in uniq):
            uniq.append(v)
    return uniq[:4]


def page_feature(base):
    b = read_batch([(base, 0x1000)], timeout=1.0, tries=1)[0]
    if not b:
        return None
    a = np.frombuffer(b, dtype=np.float32)
    if a.size < 12:
        return None
    x, y, z = a[:-2], a[1:-1], a[2:]
    sane = (np.isfinite(x) & np.isfinite(y) & np.isfinite(z) &
            (np.abs(x) < 60000) & (np.abs(y) < 60000) & (np.abs(z) < 6000) &
            ~((np.abs(x) < 1) & (np.abs(y) < 1)))
    good4 = int(sane.sum())
    good12 = int(sane[::3].sum())
    return good4, good12


def main():
    ds = dummies()
    if not ds:
        print("拿不到假人坐标")
        return
    print("目标坐标:", [tuple(round(v, 1) for v in d) for d in ds])

    total_hits = 0
    page_hits = {}
    t0 = time.time()
    for lo, hi in WINDOWS:
        a = lo
        wh = 0
        while a < hi:
            n = min(CHUNK, hi - a)
            if n <= 0x100:
                break
            b = read_batch([(a, n)], timeout=2.5, tries=1)[0]
            if b:
                arr = np.frombuffer(b, dtype=np.float32)
                if arr.size > 6:
                    x, y, z = arr[:-2], arr[1:-1], arr[2:]
                    for d in ds:
                        m = ((np.abs(x - d[0]) < TOL) &
                             (np.abs(y - d[1]) < TOL) &
                             (np.abs(z - d[2]) < TOL))
                        idx = np.nonzero(m)[0]
                        for i in idx[:8]:
                            addr = a + int(i) * 4
                            base = addr & ~0xFFF
                            page_hits.setdefault(base, []).append(
                                (addr, d))
                            wh += 1
            a += n - OVERLAP
            if time.time() - t0 > 240:
                print("  （超时，提前结束）")
                break
        total_hits += wh
        print(f"  窗口 0x{lo:X}-0x{hi:X} 命中 {wh} 处  "
              f"累计 {total_hits}  ({time.time()-t0:.0f}s)")
        if time.time() - t0 > 240:
            break

    if not page_hits:
        print("\n没有命中")
        return

    print(f"\n命中页 {len(page_hits)} 个，按 arena 特征排序：")
    rows = []
    for base, lst in page_hits.items():
        f = page_feature(base)
        if not f:
            continue
        good4, good12 = f
        rows.append((good12, good4, base, lst[0][0]))
    rows.sort(reverse=True)
    for good12, good4, base, addr in rows[:10]:
        print(f"  页 0x{base:X}  12字节步长合理坐标 {good12} 个 / "
              f"4字节 {good4} 个   首次命中 +0x{addr & 0xFFF:03X}")


if __name__ == "__main__":
    main()
