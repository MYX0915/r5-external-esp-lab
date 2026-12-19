"""kdu_arena_check.py -- 复用 KDU 的结论，在实战里验证「arena 槽指针」

KDU 的原话（apex_esp_repaired.c 注释）：
    *(lp+0x170) = 本实体在共享 Vector3 arena 里的槽地址
    该地址只保证 4 字节对齐，(q & 0xF) != 0，所以判据是 (q & 0xFFF) % 12 == 0
    实测样例：lp+0x170 = 0x00002A0E80001F54 -> arena 0x2A0E80001000, slot 327
             lp+0x178 = 0x00002A0E80031F54 -> 另一块 arena（相距 0x30000）

本脚本对「本地玩家 + 每个敌人」做同一套检查：
    1) 读 *(ent+0x170) / *(ent+0x178)，打印原始 qword
    2) 按 KDU 判据校验：> 4GB、4 字节对齐、页内偏移 % 12 == 0
    3) 校验通过就读 12 字节，打印坐标，并隔 150ms 再读一次看是否在动
    4) 同时读 +0x978 / +0x7830（我们已知的 origin）做对照
"""

import math
import os
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

OFFS = (0x170, 0x178, 0x978, 0x7830)


def rd(addr, n):
    b = read_batch([(addr, n)], timeout=0.8, tries=1)[0]
    return b if b and len(b) >= n else None


def qw(addr):
    b = read_batch([(addr, 8)], timeout=0.6, tries=1)[0]
    return struct.unpack("<Q", b)[0] if b and len(b) >= 8 else 0


def f3(addr):
    b = read_batch([(addr, 12)], timeout=0.6, tries=1)[0]
    return struct.unpack("<3f", b) if b and len(b) >= 12 else None


def local_inst():
    try:
        for line in reversed(open(r"C:\ProgramData\kmaplog.txt",
                                  encoding="utf-8", errors="replace").read().splitlines()):
            if "feed scan" in line and "local=0x" in line:
                v = int(line.split("local=0x")[1].split()[0], 16)
                if v:
                    return v
    except OSError:
        pass
    return 0


def enemies():
    out = []
    try:
        lines = open(r"C:\ProgramData\ovl_dbg.txt", encoding="utf-8",
                     errors="replace").read().splitlines()
        s = max(i for i, l in enumerate(lines) if "shm dump" in l)
        for l in lines[s:]:
            if "kind=0" in l and "hp=" in l:
                hp = int(l.split("hp=")[1].split()[0])
                if hp > 0:
                    out.append(int(l.split("inst=0x")[1].split()[0], 16))
    except Exception:
        pass
    if not out:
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
    return out[:5]


def check(ent, tag):
    print(f"\n--- {tag} 0x{ent:X} ---")
    for off in OFFS:
        q = qw(ent + off)
        if off in (0x170, 0x178):
            ok = (0x100000000 < q < 0x800000000000) and (q & 3) == 0
            slot = ok and ((q & 0xFFF) % 12 == 0)
            why = ""
            if not ok:
                why = "  <- 不像指针"
            elif not slot:
                why = "  <- 对齐但不是 12 字节槽边界"
            print(f"  *(+0x{off:03X}) = 0x{q:X}{why}")
            if ok:
                v = f3(q)
                if v:
                    time.sleep(0.15)
                    v2 = f3(q)
                    moved = (sum(abs(a - b) for a, b in zip(v, v2))
                             if v2 else 0.0)
                    print(f"      读 12 字节 -> ({v[0]:9.1f},{v[1]:9.1f},{v[2]:8.1f})"
                          f"  150ms 后变化={moved:.2f}")
                else:
                    print("      读 12 字节失败")
        else:
            v = f3(ent + off)
            if v:
                print(f"  +0x{off:04X} -> ({v[0]:9.1f},{v[1]:9.1f},{v[2]:8.1f})")
            else:
                print(f"  +0x{off:04X} -> 读不到")


def main():
    lp = local_inst()
    if lp:
        check(lp, "本地玩家")
    else:
        print("kmaplog 里没有 local=（游戏可能还没进对局）")

    for e in enemies():
        check(e, "敌人")


if __name__ == "__main__":
    main()
