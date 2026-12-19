"""pos_rate_scan.py -- 找出实体结构里「变化最快」的浮点三元组

目标：定位渲染层的实时位置（每帧或 20Hz 更新），而不是低频副本。

做法：
    · 一次请求读 ent+0x0000..0x4000，再一次读 ent+0x4000..0x8000
    · 连续采样 N 轮，统计每个 4 字节偏移处「三连 float 变化」的次数
    · 只保留：数值合理（有限、|x|,|y|<=20000、|z|<=5000、非全零）
    · 按变化次数排序，输出前 12 个，并打印末值
"""

import math
import os
import struct
import sys
import time

import numpy as np

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

SPAN = 0x8000
HALF = 0x4000
SAMPLES = 26


def rd(a, n):
    return read_batch([(a, n)], timeout=0.8, tries=1)[0]


def entities():
    lines = []
    try:
        lines = open(r"C:\ProgramData\ovl_dbg.txt", encoding="utf-8",
                     errors="replace").read().splitlines()
    except OSError:
        pass
    out = []
    if lines:
        s = max((i for i, l in enumerate(lines) if "shm dump" in l), default=-1)
        if s >= 0:
            for l in lines[s:]:
                if "kind=0" in l and "hp=100" in l and "inst=0x" in l:
                    out.append(int(l.split("inst=0x")[1].split()[0], 16))
    if not out:
        p = r"C:\ProgramData\sc_findteam.txt"
        try:
            for l in open(p, encoding="utf-8", errors="replace"):
                if "hp=100" in l and "inst=0x" in l:
                    out.append(int(l.split("inst=0x")[1].split()[0], 16))
        except OSError:
            pass
    return out[:2]


def main():
    ents = entities()
    if not ents:
        print("没有实体")
        return
    print("实体:", [hex(e) for e in ents])

    # 每个实体两块
    shapes = []
    for e in ents:
        shapes.append((e, 0x0000))
        shapes.append((e, HALF))

    prev = [None] * len(shapes)
    changes = [None] * len(shapes)
    last = [None] * len(shapes)
    t0 = time.time()
    for _ in range(SAMPLES):
        res = read_batch([(e + off, HALF) for e, off in shapes],
                         timeout=1.0, tries=1)
        for i, b in enumerate(res):
            if not b or len(b) < HALF:
                continue
            a = np.frombuffer(b, dtype=np.float32)
            x = a[:-2]
            y = a[1:-1]
            z = a[2:]
            ok = (np.isfinite(x) & np.isfinite(y) & np.isfinite(z) &
                  (np.abs(x) < 20000) & (np.abs(y) < 20000) &
                  (np.abs(z) < 5000) &
                  ~((np.abs(x) < 1) & (np.abs(y) < 1)))
            n3 = a.size - 2
            if n3 <= 0:
                continue
            if changes[i] is None or changes[i].size != n3:
                changes[i] = np.zeros(n3, dtype=np.int32)
            if prev[i] is not None and prev[i].shape == a.shape:
                d = a - prev[i]
                d = np.nan_to_num(d, nan=0.0, posinf=1e30, neginf=1e30)
                mv = (np.abs(d[:n3]) + np.abs(d[1:1 + n3]) +
                      np.abs(d[2:2 + n3])) > 0.05
                changes[i] += (mv & ok).astype(np.int32)
            prev[i] = a.copy()
            last[i] = a
        time.sleep(0.02)
    dur = time.time() - t0

    for i, (e, off) in enumerate(shapes):
        if changes[i] is None:
            print(f"\nent 0x{e:X} +0x{off:X} 读不到")
            continue
        ch = changes[i]
        order = np.argsort(-ch)[:12]
        print(f"\n=== ent 0x{e:X} 块 +0x{off:X}..+0x{off+HALF:X}  "
              f"采样 {SAMPLES} 轮 / {dur:.1f}s ===")
        shown = 0
        for k in order:
            if ch[k] < 2:
                break
            a = last[i]
            if k + 2 >= a.size:
                continue
            v = (float(a[k]), float(a[k + 1]), float(a[k + 2]))
            print(f"  ent+0x{off + int(k) * 4:05X}  变 {int(ch[k]):2d} 次"
                  f"  ({v[0]:10.2f},{v[1]:10.2f},{v[2]:9.2f})")
            shown += 1
        if shown == 0:
            print("  没有变化 >=2 次的字段（实体可能静止）")


if __name__ == "__main__":
    main()
