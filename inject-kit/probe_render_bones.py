"""probe_render_bones.py -- 验证 *(ent+0xF88)+0x140 是否是一条 0x50 步长的骨骼数组

背景（来自 KDU 项目 apex_esp_repaired.c 的实测表）：
    *(ent+0xF88) + 0x140 / 0x190 / 0x1E0 / 0x230 / 0x320 / 0x370 / 0x3C0
    间隔恰好是 0x50（0x230 -> 0x320 跨 3 格，说明 [4][5] 在 0x280 / 0x2D0）
    => 很可能是「渲染侧骨骼副本」，每个条目 0x50 字节

本探针做四件事：
    1) 读每个敌方实体的 *(ent+0xF88) 指针，dump 0x0000..0x1200
    2) 按 0x50 步长在 +0x140 处逐条解析，两种布局都试：
         3x4 在前（平移 +0x0C / +0x1C / +0x2C）
         4x4 在前（平移 +0x30 / +0x34 / +0x38）
       统计「正交条目」的连续长度与 z 序列形状
    3) 同时读 *(ent+0x170) 与 *(ent+0x178) 两个 arena 槽，
       dump 各自前后 16 个槽，检查是否属于同一实体的多个部位
    4) 打印与「世界坐标 + 身高」的一致性判断

用法（overlay 必须先关掉，否则会抢驱动请求文件）：
    python probe_render_bones.py
"""

import math
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


def qword(addr):
    b = read_batch([(addr, 8)], timeout=0.8, tries=1)[0]
    return struct.unpack("<Q", b)[0] if b and len(b) >= 8 else 0


def blob(addr, n):
    return read_batch([(addr, n)], timeout=1.0, tries=1)[0]


def rows_ok(f, off):
    """off 处三行是否接近单位正交"""
    for r in range(3):
        v = f[off + r * 4: off + r * 4 + 3]
        n = math.sqrt(sum(x * x for x in v))
        if not (0.85 < n < 1.15):
            return False
    r0 = f[off: off + 3]
    r1 = f[off + 4: off + 7]
    r2 = f[off + 8: off + 11]
    d01 = sum(a * b for a, b in zip(r0, r1))
    d02 = sum(a * b for a, b in zip(r0, r2))
    d12 = sum(a * b for a, b in zip(r1, r2))
    return abs(d01) < 0.25 and abs(d02) < 0.25 and abs(d12) < 0.25


def trans_3x4(f, off):
    return (f[off + 3], f[off + 7], f[off + 11])


def trans_4x4(f, off):
    return (f[off + 12], f[off + 13], f[off + 14])


def dump_entries(buf, base_off, stride, limit, getter, tag):
    """在 buf 的 base_off 起按 stride 逐条解析"""
    n = len(buf) // 4
    f = struct.unpack("<%df" % n, buf[: n * 4])
    out = []
    for i in range(limit):
        off = base_off + i * stride
        if off + 12 > n:
            break
        ok = rows_ok(f, off)
        t = getter(f, off)
        sane = all(math.isfinite(v) and abs(v) < 60000 for v in t) and \
            not (abs(t[0]) < 1 and abs(t[1]) < 1)
        out.append((i, ok, sane, t))
    run = 0
    best = 0
    for _, ok, sane, _ in out:
        if ok and sane:
            run += 1
            best = max(best, run)
        else:
            run = 0
    zs = [t[2] for _, ok, sane, t in out if ok and sane]
    print(f"  [{tag}] stride=0x{stride:X} 正交且合理条目={sum(1 for _,o,s,_ in out if o and s)}"
          f"/{len(out)}  最长连续={best}  z范围={min(zs) if zs else 0:.1f}..{max(zs) if zs else 0:.1f}")
    for i, ok, sane, t in out[:12]:
        flag = "OK " if (ok and sane) else "  -"
        print(f"    {flag} [{i:2d}] ({t[0]:10.1f},{t[1]:10.1f},{t[2]:9.1f})")
    return best


def main():
    import re
    LOG = r"C:\ProgramData\ovl_dbg.txt"
    insts = []
    try:
        lines = open(LOG, encoding="utf-8", errors="replace").read().splitlines()
        start = max(i for i, l in enumerate(lines) if "shm dump" in l)
        for l in lines[start:]:
            if "kind=0" in l and "hp=" in l:
                hp = int(l.split("hp=")[1].split()[0])
                inst = int(l.split("inst=0x")[1].split()[0], 16)
                if hp > 0:
                    insts.append(inst)
    except Exception as ex:
        print("读 ovl_dbg.txt 失败:", ex)

    if not insts:
        # 退路：从 findteam 列表取；列表不存在就自己发一次 findteam
        fpath = r"C:\ProgramData\sc_findteam.txt"
        if not os.path.exists(fpath) or time.time() - os.path.getmtime(fpath) > 120:
            try:
                import probe_bones as P
                P.send("findteam 97\r\n")
                time.sleep(6)
            except Exception as ex:
                print("findteam 发送失败:", ex)
        try:
            for l in open(fpath, encoding="utf-8", errors="replace"):
                if "hp=100" in l and "inst=0x" in l:
                    insts.append(int(l.split("inst=0x")[1].split()[0], 16))
        except OSError:
            pass
    insts = insts[:4]
    if not insts:
        print("没有敌人实例：请先进对局/靶场，并让 overlay 写过一次 shm dump")
        return
    print("实体:", [hex(i) for i in insts])

    for inst in insts:
        print(f"\n=== ent 0x{inst:X} ===")

        # ---- A) *(ent+0xF88) ----
        ptr = qword(inst + 0xF88)
        print(f"  *(ent+0xF88) = 0x{ptr:X}")
        if 0x10000 < ptr < 0x7FFFFFFFFFFF:
            buf = blob(ptr, 0x1200)
            if not buf:
                print("  读不到对象内容")
            else:
                dump_entries(buf, 0x140, 0x50, 46,
                             lambda f, o: trans_3x4(f, o), "3x4@0x50")
                dump_entries(buf, 0x140, 0x50, 46,
                             lambda f, o: trans_4x4(f, o), "4x4@0x50")
                dump_entries(buf, 0x000, 0x50, 36,
                             lambda f, o: trans_4x4(f, o), "4x4@0x50(base0)")
        else:
            print("  指针不可用（<=0x10000 或超出范围）")

        # ---- B) arena 槽 ent+0x170 / ent+0x178 ----
        for off in (0x170, 0x178):
            q = qword(inst + off)
            if not (0x100000000 < q < 0x800000000000) or (q & 0x3):
                print(f"  *(ent+0x{off:X}) = 0x{q:X}  不像 arena 槽指针")
                continue
        # 取 0x170 的槽，向前后各展开 16 个槽
        q = qword(inst + 0x170)
        if 0x100000000 < q < 0x800000000000 and not (q & 0x3):
            base = q & ~0xFFF
            b = blob(base, 0x1000)
            if b:
                n = len(b) // 4
                f = struct.unpack("<%df" % n, b[:n * 4])
                mine = (q - base) // 12
                print(f"  arena 0x{base:X} 自身槽 #{mine}")
                for k in range(max(0, mine - 4), min(16384, mine + 5)):
                    o = k * 3
                    if o + 3 <= n:
                        x, y, z = f[o], f[o + 1], f[o + 2]
                        mark = " <=self" if k == mine else ""
                        print(f"    [{k:5d}] ({x:10.1f},{y:10.1f},{z:8.1f}){mark}")
        time.sleep(0.2)


if __name__ == "__main__":
    main()
