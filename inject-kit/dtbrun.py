"""dtbrun.py -- 跑 dtbcheck 连续采样并汇总结果

用法：
    python dtbrun.py cam      本地玩家相机（持续变化）
    python dtbrun.py matrix   渲染矩阵槽（*(ent+0xF88)+0xA0）
    python dtbrun.py origin   ent+0x7830
    python dtbrun.py va <hex> [ms]
"""

import re
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch, send

LOG = r"C:\ProgramData\kmaplog.txt"


def local_inst():
    for l in reversed(open(LOG, encoding="utf-8", errors="replace").read().splitlines()):
        if "local=0x" in l:
            v = int(l.split("local=0x")[1].split()[0], 16)
            if v:
                return v
    return 0


def first_enemy():
    arr = 0
    for l in reversed(open(LOG, encoding="utf-8", errors="replace").read().splitlines()):
        if "arr=0x" in l:
            arr = int(l.split("arr=0x")[1].split()[0], 16)
            break
    if not arr:
        return 0
    for base in range(0, 65536 * 0x20, 0x10000):
        buf = read_batch([(arr + base, 0x10000)], timeout=1.0, tries=1)[0]
        if not buf:
            continue
        for off in range(0, len(buf) - 0x20, 0x20):
            q = struct.unpack_from("<Q", buf, off)[0]
            if not (0x10000 < q < 0x7FFFFFFFFFFF) or (q & 7):
                continue
            # 再校验 signifier 以 player/npc_ 开头，避免选到随机对象
            sp = read_batch([(q + 0x478, 8)], timeout=0.3, tries=1)[0]
            if not sp:
                continue
            sm = struct.unpack("<Q", sp)[0]
            if not (0x10000 < sm < 0x7FFFFFFFFFFF):
                continue
            nm = read_batch([(sm, 16)], timeout=0.3, tries=1)[0]
            if not nm or not (nm.startswith(b"player") or nm.startswith(b"npc_")):
                continue
            b = read_batch([(q + 0x330, 4)], timeout=0.3, tries=1)[0]
            if not b:
                continue
            hp = struct.unpack("<i", b)[0]
            if 0 < hp <= 200:
                return q
    return 0


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "cam"
    ms = 10000
    if len(sys.argv) > 2:
        try:
            ms = int(sys.argv[2])
        except ValueError:
            pass

    lp = local_inst()
    if not lp:
        print("拿不到本地玩家（先进入对局）")
        return

    if mode == "cam":
        va = lp + 0x1F78
    elif mode == "origin":
        va = lp + 0x7830
    elif mode == "matrix":
        ent = first_enemy() or lp
        b = read_batch([(ent + 0xF88, 8)], timeout=0.8, tries=1)[0]
        if not b:
            print("读不到 *(0xF88)")
            return
        q = struct.unpack("<Q", b)[0]
        va = q + 0xA0
    else:
        va = int(mode, 16)

    print("地址 0x%X 时长 %dms" % (va, ms))
    send("dtbcheck %X %d\r\n" % (va, ms))
    time.sleep(ms / 1000.0 + 4)
    lines = open(LOG, encoding="utf-8", errors="replace").read().splitlines()
    tail = [l for l in lines[-40:] if "dtb" in l or "neighbor" in l]
    print("\n".join(tail))


if __name__ == "__main__":
    main()
