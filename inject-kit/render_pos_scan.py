"""render_pos_scan.py -- 在渲染侧区域找「连续更新」的位置

已知：
    ent+0x978  模拟原点，约 1Hz 才写一次（假人移动时也是）
    ent+0x7FE0 起是四元数（朝向），>=6Hz 更新
    => 平滑位移来自渲染/动画侧，目标在 0x7C00..0x8000 一带

本探针在指定窗口内高频采样，找出：
    1) 三元组与世界坐标接近（<500 单位）
    2) 变化次数接近采样上限（说明每帧都在动）
"""

import math
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

WIN_START = 0x7C00
WIN_LEN = 0x400
SAMPLES = 30


def read(addr, n):
    b = read_batch([(addr, n)], timeout=1.0, tries=1)[0]
    return b if b and len(b) >= n else None


def entity_and_pos():
    p = r"C:\ProgramData\sc_findteam.txt"
    if not os.path.exists(p) or time.time() - os.path.getmtime(p) > 120:
        import probe_bones as P
        P.send("findteam 97\r\n")
        time.sleep(6)
    best = None
    try:
        for l in open(p, encoding="utf-8", errors="replace"):
            if "hp=100" in l and "inst=0x" in l and "pos=(" in l:
                inst = int(l.split("inst=0x")[1].split()[0], 16)
                body = l.split("pos=(")[1].split(")")[0]
                pos = [float(t) for t in body.split(",")]
                if best is None:
                    best = (inst, pos)
    except OSError:
        pass
    return best


def main():
    got = entity_and_pos()
    if not got:
        print("没有实体")
        return
    ent, ref = got
    print(f"实体 0x{ent:X}  世界坐标=({ref[0]:.1f},{ref[1]:.1f},{ref[2]:.1f})")

    series = {}
    t0 = time.time()
    for _ in range(SAMPLES):
        b = read(ent + WIN_START, WIN_LEN)
        if b:
            for off in range(0, WIN_LEN - 12, 4):
                v = struct.unpack_from("<3f", b, off)
                if not all(math.isfinite(q) for q in v):
                    continue
                series.setdefault(off, []).append(v)
        time.sleep(0.02)
    dur = time.time() - t0
    print(f"采样 {SAMPLES} 轮 / {dur:.1f}s（约 {SAMPLES/dur:.1f}Hz）")

    rows = []
    for off, s in series.items():
        if len(s) < SAMPLES // 2:
            continue
        ch = sum(1 for a, b in zip(s, s[1:]) if a != b)
        last = s[-1]
        d_ref = math.dist(last, ref)
        m = math.sqrt(sum(q * q for q in last))
        rows.append((ch, d_ref, off, last, m))

    rows.sort(key=lambda t: (-t[0], t[1]))
    print("\n按变化次数排序（前 16）：")
    print("   offset  变化  距实体位置   末值                          模长")
    for ch, d, off, v, m in rows[:16]:
        near = " <=位置样" if d < 500 else ""
        print(f"  +0x{WIN_START+off:04X}  {ch:2d}/{SAMPLES-1}  {d:8.1f}  "
              f"({v[0]:10.2f},{v[1]:10.2f},{v[2]:9.2f}) {m:9.2f}{near}")


if __name__ == "__main__":
    main()
