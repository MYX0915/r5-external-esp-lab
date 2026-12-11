"""pos_hot_scan.py -- 在实体结构里找「刷新最快」的内联坐标字段

思路：
    我们已经知道 +0x978（假人）/ +0x7830（真人）是坐标，但只有 2~4 Hz。
    本探针把整个实体结构扫一遍，找出所有「像坐标」的 float 三元组，
    然后对它们做高频采样，按「变化次数」排序——最快的那份才是实时源。

步骤：
    1) 读 ent 0..SPAN，找出所有 offset 处三连 float 合理、且与参考坐标接近的候选
    2) 用一次批量请求同时读所有候选，重复 N 次（约 15ms 一次）
    3) 统计每个候选的变化次数与累计位移
"""

import math
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

SPAN = 0x8000
NEAR = 800.0          # 与参考坐标的距离上限（世界单位）
SAMPLES = 24


def read(addr, n):
    b = read_batch([(addr, n)], timeout=1.0, tries=1)[0]
    return b if b and len(b) >= n else None


def sane(x, y, z):
    if not all(math.isfinite(v) for v in (x, y, z)):
        return False
    if abs(x) > 60000 or abs(y) > 60000 or abs(z) > 6000:
        return False
    if abs(x) < 1 and abs(y) < 1:
        return False
    return True


def entities():
    out = []
    p = r"C:\ProgramData\sc_findteam.txt"
    if not os.path.exists(p) or time.time() - os.path.getmtime(p) > 180:
        import probe_bones as P
        P.send("findteam 97\r\n")
        time.sleep(6)
    try:
        for l in open(p, encoding="utf-8", errors="replace"):
            if "hp=100" in l and "inst=0x" in l and "pos=(" in l:
                inst = int(l.split("inst=0x")[1].split()[0], 16)
                body = l.split("pos=(")[1].split(")")[0]
                xyz = [float(t) for t in body.split(",")]
                out.append((inst, xyz))
    except OSError:
        pass
    return out[:2]


def main():
    ents = entities()
    if not ents:
        print("拿不到实体：先进靶场")
        return

    for ent, ref in ents:
        print(f"\n=== ent 0x{ent:X}  参考坐标=({ref[0]:.1f},{ref[1]:.1f},{ref[2]:.1f}) ===")
        buf = read(ent, SPAN)
        if not buf:
            print("  读不到")
            continue

        cands = []
        for off in range(0, SPAN - 12, 4):
            x, y, z = struct.unpack_from("<3f", buf, off)
            if not sane(x, y, z):
                continue
            d = math.dist((x, y, z), ref)
            if d > NEAR:
                continue
            cands.append(off)
        print(f"  像坐标且距参考 <{NEAR:.0f} 的候选 {len(cands)} 个")

        if not cands:
            continue
        # 所有候选放进同一次批量请求，每样本一次往返
        prev = {}
        changes = {c: 0 for c in cands}
        travel = {c: 0.0 for c in cands}
        dur0 = time.time()
        for _ in range(SAMPLES):
            ops = [(ent + c, 12) for c in cands]
            res = read_batch(ops, timeout=0.8, tries=1)
            for c, b in zip(cands, res):
                if not b or len(b) < 12:
                    continue
                v = struct.unpack('<3f', b)
                if not sane(*v):
                    continue
                old = prev.get(c)
                if old:
                    d = sum(abs(a - bb) for a, bb in zip(v, old))
                    if d > 0.05:
                        changes[c] += 1
                        travel[c] += d
                prev[c] = v
            time.sleep(0.02)
        dur = time.time() - dur0

        rank = sorted(changes.items(), key=lambda kv: -kv[1])[:12]
        print(f"  采样 {SAMPLES} 轮 / {dur:.1f}s，变化次数排序：")
        for off, n in rank:
            v = prev.get(off)
            if not v:
                continue
            print(f"    ent+0x{off:04X} 变化 {n:2d} 次  位移 {travel[off]:9.1f}  "
                  f"末值=({v[0]:9.1f},{v[1]:9.1f},{v[2]:8.1f})")


if __name__ == "__main__":
    main()
