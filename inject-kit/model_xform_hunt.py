"""model_xform_hunt.py -- 路线2：从实体指针跳到「模型实例」，找每帧更新的世界变换

背景：
    实体自身的 0..0x8000 里没有每帧更新的世界坐标（实测只有共享常数在跳），
    但 studiohdr = ent+0xFD0 是可读的，说明模型/渲染组件在指针后面。
    渲染层的位置一定在「模型实例」里，且每帧更新。

做法：
    1) 在实体里枚举指针候选（8 字节对齐、像堆指针）
    2) 逐个跟一层，读目标块 0x800 字节
    3) 在块里找「正交 3x3 + 平移」的矩阵（两种布局都试）
       平移要求落在世界量级（500..40000）
    4) 对命中的候选隔 120ms 再读一次，看平移是否变化
    5) 按「有矩阵 + 在变化」排序输出

用法（overlay 可开可关，但探针要独占用驱动请求通道时建议关掉）：
    python model_xform_hunt.py
"""

import math
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

ENT_SPAN = 0x2000          # 枚举实体内指针的范围（studiohdr 在 0xFD0）
BLK = 0x800                # 每个候选目标的读取长度
MAX_CAND = 40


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
        try:
            for l in open(r"C:\ProgramData\sc_findteam.txt", encoding="utf-8",
                          errors="replace"):
                if "hp=100" in l and "inst=0x" in l:
                    out.append(int(l.split("inst=0x")[1].split()[0], 16))
        except OSError:
            pass
    return out[:2]


def orthonormal(f, off):
    """off 处 3x3 是否接近正交"""
    r = []
    for i in range(3):
        v = f[off + i * 4: off + i * 4 + 3]
        n = math.sqrt(sum(x * x for x in v))
        if not (0.85 < n < 1.15):
            return False
        r.append(v)
    d01 = sum(a * b for a, b in zip(r[0], r[1]))
    d02 = sum(a * b for a, b in zip(r[0], r[2]))
    d12 = sum(a * b for a, b in zip(r[1], r[2]))
    return abs(d01) < 0.25 and abs(d02) < 0.25 and abs(d12) < 0.25


def worldish(v):
    return (all(math.isfinite(x) for x in v) and
            500.0 < max(abs(v[0]), abs(v[1])) < 40000.0 and
            abs(v[2]) < 8000.0)


def matrices_in(blob):
    """返回 [(块内偏移, 平移)] —— 找 4x4（平移 +0x30）与 3x4（平移 +0x0C）"""
    n = len(blob) // 4
    f = struct.unpack("<%df" % n, blob[: n * 4])
    out = []
    for off in range(0, n - 16):
        if off % 4:
            continue
        # 4x4：平移在 +12,+13,+14
        if orthonormal(f, off):
            t = (f[off + 12], f[off + 13], f[off + 14])
            if worldish(t):
                out.append((off * 4, t, "4x4"))
                continue
            # 3x4：平移在 +3,+7,+11
            t = (f[off + 3], f[off + 7], f[off + 11])
            if worldish(t):
                out.append((off * 4, t, "3x4"))
    return out


def main():
    ents = entities()
    if not ents:
        print("没有实体：先进靶场/对局")
        return

    for ent in ents:
        print(f"\n=== ent 0x{ent:X} ===")
        buf = rd(ent, ENT_SPAN)
        if not buf:
            print("  实体读不到")
            continue

        cands = []
        for off in range(0, ENT_SPAN - 8, 8):
            q = struct.unpack_from("<Q", buf, off)[0]
            if 0x10000 < q < 0x7FFFFFFFFFFF and (q & 7) == 0:
                cands.append((off, q))
        print(f"  指针候选 {len(cands)} 个，逐个跟一层找矩阵 ...")

        # studiohdr 在 0xFD0 附近，优先看这一带
        cands.sort(key=lambda t: (0 if 0xF00 <= t[0] <= 0x1200 else 1, t[0]))
        found = []
        for off, q in cands:
            blk = rd(q, BLK)
            if not blk:
                continue
            ms = matrices_in(blk)
            if ms:
                found.append((off, q, ms[0]))

        if not found:
            print("  一层指针目标里没有「正交+世界量级平移」的矩阵")
            continue

        print(f"  命中 {len(found)} 个候选，检验是否在变化：")
        for off, q, (moff, t, kind) in found[:8]:
            time.sleep(0.12)
            blk2 = rd(q, BLK)
            moved = None
            if blk2:
                ms2 = matrices_in(blk2)
                if ms2:
                    t2 = ms2[0][1]
                    moved = sum(abs(a - b) for a, b in zip(t, t2))
            tag = "变动" if (moved or 0) > 0.05 else "静止"
            print(f"    ent+0x{off:04X} -> 0x{q:X}  {kind}@{moff:+d}  "
                  f"t=({t[0]:9.1f},{t[1]:9.1f},{t[2]:8.1f})  "
                  f"120ms 变化={moved if moved is not None else 'n/a'}  {tag}")


if __name__ == "__main__":
    main()
