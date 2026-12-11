"""local_offset_hunt.py -- 验证「world = local + cell*CELL」假设

现象：ent+0x978 的坐标在实体移动时只变 ~1Hz，但画面是连续的。
Apex（Source 引擎）常用「格子坐标 + 局部偏移」表示位置：
    格子只在跨格时变（低频），局部偏移连续变（高频）。

本探针：
    1) 读一个正在移动的实体的世界坐标（+0x978）与整段结构
    2) 找出所有「分量都落在 [-100, 8192)」的浮点三元组（像局部偏移）
    3) 分多批把它们全部采样（每批 ≤100 个地址），共 N 轮
    4) 报告「几乎每轮都在变」的候选，并给出与 (world mod CELL) 的吻合度
"""

import math
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

SPAN = 0x8000
SAMPLES = 20
CELLS = (1024.0, 2048.0, 4096.0, 8192.0, 16384.0)


def read(addr, n):
    b = read_batch([(addr, n)], timeout=1.0, tries=1)[0]
    return b if b and len(b) >= n else None


def entities():
    out = []
    p = r"C:\ProgramData\sc_findteam.txt"
    if not os.path.exists(p) or time.time() - os.path.getmtime(p) > 120:
        import probe_bones as P
        P.send("findteam 97\r\n")
        time.sleep(6)
    try:
        for l in open(p, encoding="utf-8", errors="replace"):
            if "hp=100" in l and "inst=0x" in l and "pos=(" in l:
                inst = int(l.split("inst=0x")[1].split()[0], 16)
                body = l.split("pos=(")[1].split(")")[0]
                out.append((inst, [float(t) for t in body.split(",")]))
    except OSError:
        pass
    return out[:1]


def batch_sample(addrs, samples):
    """多批采样，返回 {addr: [(x,y,z), ...]}"""
    series = {a: [] for a in addrs}
    for _ in range(samples):
        for i in range(0, len(addrs), 100):
            chunk = addrs[i:i + 100]
            res = read_batch([(a, 12) for a in chunk], timeout=0.8, tries=1)
            for a, b in zip(chunk, res):
                if b and len(b) >= 12:
                    series[a].append(struct.unpack("<3f", b))
        time.sleep(0.01)
    return series


def main():
    ents = entities()
    if not ents:
        print("没有实体")
        return
    ent, ref = ents[0]
    print(f"实体 0x{ent:X}  世界坐标=({ref[0]:.1f},{ref[1]:.1f},{ref[2]:.1f})")

    buf = read(ent, SPAN)
    if not buf:
        print("读不到实体")
        return

    cands = []
    for off in range(0, SPAN - 12, 4):
        x, y, z = struct.unpack_from("<3f", buf, off)
        if not all(math.isfinite(v) for v in (x, y, z)):
            continue
        if not all(-100.0 <= v < 16384.0 for v in (x, y, z)):
            continue
        if abs(x) < 1 and abs(y) < 1:
            continue
        cands.append(off)
    print(f"「像局部偏移」的候选 {len(cands)} 个（全量采样）")

    if not cands:
        return
    addrs = [ent + c for c in cands]
    print(f"采样 {SAMPLES} 轮 ...")
    t0 = time.time()
    series = batch_sample(addrs, SAMPLES)
    dur = time.time() - t0

    rows = []
    for c, a in zip(cands, addrs):
        s = series[a]
        if len(s) < SAMPLES // 2:
            continue
        ch = sum(1 for p, q in zip(s, s[1:]) if p != q)
        rows.append((ch, c, s[-1]))
    rows.sort(reverse=True)

    print(f"用时 {dur:.1f}s，按变化次数排序（前 12）：")
    for ch, c, v in rows[:12]:
        hz = ch / dur if dur else 0
        # 与世界坐标 mod CELL 的吻合度
        best = ""
        for cell in CELLS:
            lx = ref[0] % cell
            if abs(abs(v[0]) - lx) < 50 or abs(abs(v[0]) - (cell - lx)) < 50:
                best = f"  与世界 x mod {cell:.0f}={lx:.0f} 吻合"
                break
        print(f"    ent+0x{c:04X}  变{ch:2d}/{SAMPLES-1} ({hz:4.1f}Hz)  "
              f"末值=({v[0]:9.2f},{v[1]:9.2f},{v[2]:8.2f}){best}")


if __name__ == "__main__":
    main()
