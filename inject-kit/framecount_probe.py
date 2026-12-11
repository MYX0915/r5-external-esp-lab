"""framecount_probe.py -- 找每帧自增的计数器（只读帧时钟）

用途：不做 hook 也能和游戏帧对齐。
    游戏在 GlobalVars 里维护 framecount（每帧 +1）和 curtime（每帧 +frametime）。
    只读它 → overlay 只在它变化时刷新/绘制 → 数据与画面同帧，无需注入。

本探针对 `module + GlobalVars` 指向的结构做高频采样，
找出「每轮都变、且呈单调 +1 或线性增长」的字段。
"""

import math
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

GV_RVA = 0x365A090      # refs/apex-offsets-26772072.hpp
SPAN = 0x100
SAMPLES = 40


def rd(a, n):
    return read_batch([(a, n)], timeout=1.0, tries=1)[0]


def module_base():
    try:
        for l in reversed(open(r"C:\ProgramData\kmaplog.txt",
                               encoding="utf-8",
                               errors="replace").read().splitlines()):
            if "feed scan" in l and "mb=0x" in l:
                return int(l.split("mb=0x")[1].split()[0], 16)
    except OSError:
        pass
    return 0


def main():
    mb = module_base()
    if not mb:
        print("拿不到模块基址（游戏没运行或没进对局）")
        return
    print(f"module = 0x{mb:X}   GlobalVars RVA = 0x{GV_RVA:X}")

    b = rd(mb + GV_RVA, 8)
    if not b:
        print("读不到 GlobalVars 指针")
        return
    gv = struct.unpack("<Q", b)[0]
    print(f"GlobalVars -> 0x{gv:X}")
    if not (0x10000 < gv < 0x7FFFFFFFFFFF):
        # 有的版本 GlobalVars 是内联结构而不是指针
        print("  不是指针，按内联结构直接读")
        gv = mb + GV_RVA

    series = {}
    t0 = time.time()
    for _ in range(SAMPLES):
        blk = rd(gv, SPAN)
        if blk:
            for off in range(0, SPAN - 8, 4):
                v = struct.unpack_from("<i", blk, off)[0]
                f = struct.unpack_from("<f", blk, off)[0]
                series.setdefault(off, {"i": [], "f": []})
                series[off]["i"].append(v)
                series[off]["f"].append(f)
        time.sleep(0.012)
    dur = time.time() - t0
    print(f"采样 {SAMPLES} 轮 / {dur:.2f}s ({SAMPLES/dur:.0f}Hz)")

    rows = []
    for off, d in series.items():
        iv = d["i"]
        fv = d["f"]
        if len(iv) < SAMPLES // 2:
            continue
        # 整数：单调递增且每轮都变
        inc = all(b2 > a2 for a2, b2 in zip(iv, iv[1:]))
        di = (iv[-1] - iv[0]) / max(1, len(iv) - 1)
        # 浮点：单调增且值合理
        finc = all(b2 > a2 for a2, b2 in zip(fv, fv[1:])) and \
            all(math.isfinite(x) for x in fv) and fv[0] > 0
        if inc and 0 < di <= 3:
            rows.append(("int ", off, iv[0], iv[-1], di))
        elif finc:
            rows.append(("float", off, fv[0], fv[-1],
                         (fv[-1] - fv[0]) / max(1, len(fv) - 1)))

    rows.sort(key=lambda r: -abs(r[4]))
    print("\n单调递增的候选（最可能是 framecount / curtime）：")
    for kind, off, v0, v1, d in rows[:10]:
        if kind == "int ":
            print(f"  +0x{off:03X}  int   {int(v0)} -> {int(v1)}   "
                  f"每轮 +{d:.2f}")
        else:
            print(f"  +0x{off:03X}  float {v0:.3f} -> {v1:.3f}   "
                  f"每轮 +{d:.4f}  (≈{1/d if d else 0:.0f} Hz)")
    if not rows:
        print("  没有单调递增字段（可能采样太慢或 GlobalVars 结构不同）")


if __name__ == "__main__":
    main()
