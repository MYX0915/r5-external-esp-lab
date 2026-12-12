"""deathbox_probe.py -- 验证「死亡箱 = signifier player 但 hp<=0」的假设

做法：遍历 cl_entitylist，对每个实体读
    signifier(+0x478 解引用)  hp(+0x330)  team(+0x378?)  模型路径(+0x30 解引用)
只列出 signifier 为 player/npc_* 的，看哪些 hp<=0、模型是不是箱子类。
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

STRIDE = 0x20
MAXSLOT = 65536
CHUNK = 0x10000


def rd(a, n):
    b = read_batch([(a, n)], timeout=1.0, tries=1)[0]
    return b if b and len(b) == n else None


def arr_and_cam():
    arr = 0
    cam = None
    for line in reversed(open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
                              errors="replace").read().splitlines()):
        if not arr and "arr=0x" in line:
            arr = int(line.split("arr=0x")[1].split()[0], 16)
        if cam is None and "cam=(" in line:
            body = line.split("cam=(")[1].split(")")[0]
            try:
                cam = tuple(float(t) for t in body.split(","))
            except ValueError:
                pass
        if arr and cam:
            break
    return arr, cam


def cstr(q, n=80):
    s = rd(q, n)
    if not s:
        return ""
    t = s.split(b"\0")[0].decode("latin1", "replace")
    return "".join(c if 32 <= ord(c) < 127 else "?" for c in t)


def main():
    arr, cam = arr_and_cam()
    if not arr:
        print("拿不到 EntityList")
        return
    print("EntityList 0x%X" % arr)

    rows = []
    seen = set()
    for base in range(0, MAXSLOT * STRIDE, CHUNK):
        buf = rd(arr + base, CHUNK)
        if not buf:
            continue
        for off in range(0, CHUNK - STRIDE, STRIDE):
            q = struct.unpack_from("<Q", buf, off)[0]
            if not (0x10000 < q < 0x7FFFFFFFFFFF) or (q & 7):
                continue
            if q in seen:
                continue
            seen.add(q)
            sp = rd(q + 0x478, 8)
            if not sp:
                continue
            sm = struct.unpack("<Q", sp)[0]
            if not (0x10000 < sm < 0x7FFFFFFFFFFF):
                continue
            nm = cstr(sm, 40)
            if not (nm.startswith("player") or nm.startswith("npc_")):
                continue
            b2 = rd(q + 0x320, 0x60)          # 一次读 hp..模型指针附近
            hp = None
            if b2:
                hp = struct.unpack_from("<i", b2, 0x10)[0]   # +0x330
            mp = rd(q + 0x30, 8)
            path = ""
            if mp:
                mptr = struct.unpack("<Q", mp)[0]
                if 0x10000 < mptr < 0x7FFFFFFFFFFF:
                    path = cstr(mptr, 80)
            pos = rd(q + 0x7830, 12)
            xyz = None
            if pos:
                xyz = struct.unpack("<3f", pos)
                if not all(math.isfinite(v) and abs(v) < 60000 for v in xyz):
                    xyz = None
            rows.append((nm, hp, path, xyz, q))

    print("player/npc 类实体 %d 个" % len(rows))
    print("\n  signifier   hp    模型路径                                     坐标")
    for nm, hp, path, xyz, q in rows[:30]:
        ps = "(%.0f,%.0f,%.0f)" % xyz if xyz else "(无)"
        print("  %-10s %-5s %-42s %s" % (nm, hp if hp is not None else "?", path, ps))

    dead = [r for r in rows if r[1] is not None and r[1] <= 0]
    print("\nhp<=0 的 player 类实体 %d 个（疑似死亡箱/尸体）：" % len(dead))
    for nm, hp, path, xyz, q in dead[:20]:
        ps = "(%.0f,%.0f,%.0f)" % xyz if xyz else "(无)"
        print("  0x%-11X hp=%-4d %-42s %s" % (q, hp, path, ps))


if __name__ == "__main__":
    main()
