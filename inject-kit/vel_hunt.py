"""vel_hunt.py -- 找高频变化的浮点三元组（速度/插值源）

坐标字段 ent+0x978 只更新 <1Hz，但实体结构里可能有更新更快的量
（速度、插值参数、动画位移）。若找到 ~20Hz 以上的速度场，
就能「位置低频 + 速度高频积分」得到平滑轨迹。

判据：
    1) 三连 float 都有限、|x|,|y| <= 20000、|z| <= 5000
    2) 模长在 [0.5, 5000]（排掉 0 和天文数字）
    3) 3 秒内变化次数 >= 8（即 >= 2.7Hz）
    4) 变化是「连续小幅」而不是单次跳变（累计位移/变化次数 适中）
"""

import math
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

SPAN = 0x8000
SAMPLES = 40
DT = 0.05


def read(addr, n):
    b = read_batch([(addr, n)], timeout=1.0, tries=1)[0]
    return b if b and len(b) >= n else None


def ok_vec(x, y, z):
    if not all(math.isfinite(v) for v in (x, y, z)):
        return False
    if abs(x) > 20000 or abs(y) > 20000 or abs(z) > 5000:
        return False
    m = math.sqrt(x * x + y * y + z * z)
    return 0.5 < m < 5000.0


def entities():
    out = []
    p = r"C:\ProgramData\sc_findteam.txt"
    if not os.path.exists(p) or time.time() - os.path.getmtime(p) > 120:
        import probe_bones as P
        P.send("findteam 97\r\n")
        time.sleep(6)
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

    for ent in ents:
        print(f"\n=== ent 0x{ent:X} ===")
        buf = read(ent, SPAN)
        if not buf:
            print("  读不到")
            continue

        cands = []
        for off in range(0, SPAN - 12, 4):
            v = struct.unpack_from("<3f", buf, off)
            if ok_vec(*v):
                cands.append(off)
        print(f"  模长合理的候选 {len(cands)} 个")

        prev = {}
        ch = {c: 0 for c in cands}
        mv = {c: 0.0 for c in cands}
        t0 = time.time()
        for _ in range(SAMPLES):
            ops = [(ent + c, 12) for c in cands][:120]
            res = read_batch(ops, timeout=0.8, tries=1)
            for c, b in zip(cands, res):
                if not b or len(b) < 12:
                    continue
                v = struct.unpack("<3f", b)
                if not ok_vec(*v):
                    continue
                o = prev.get(c)
                if o:
                    d = sum(abs(a - bb) for a, bb in zip(v, o))
                    if d > 0.001:
                        ch[c] += 1
                        mv[c] += d
                prev[c] = v
            time.sleep(DT)
        dur = time.time() - t0

        rank = [ (c, n) for c, n in sorted(ch.items(), key=lambda kv: -kv[1]) if n >= 5 ][:14]
        print(f"  采样 {SAMPLES} 轮 / {dur:.1f}s，变化 >=5 次的候选：")
        for c, n in rank:
            v = prev.get(c)
            if not v:
                continue
            hz = n / dur
            print(f"    ent+0x{c:04X}  变化{n:3d} ({hz:4.1f}Hz)  位移{mv[c]:9.1f}  "
                  f"末值=({v[0]:9.2f},{v[1]:9.2f},{v[2]:8.2f})")


if __name__ == "__main__":
    main()
