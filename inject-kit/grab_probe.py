"""grab_probe.py -- 从本地玩家的 LootGrabber 字段找「正在看的物品」

偏移表：m_lootBeingGrabbed = 0x1668, m_lootGrabDist = 0x166C, m_lootGrabberType = 0x1662

玩家对着地上的物品时，这些字段应该指向那个物品实体。
拿到指针后直接读它的模型路径，就能识别是什么东西。
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


def rd(a, n):
    b = read_batch([(a, n)], timeout=0.8, tries=1)[0]
    return b if b and len(b) >= n else None


def local_inst():
    for line in reversed(open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
                              errors="replace").read().splitlines()):
        if "local=0x" in line:
            v = int(line.split("local=0x")[1].split()[0], 16)
            if v:
                return v
    return 0


def cstr(q, n=96):
    s = rd(q, n)
    if not s:
        return None
    return s.split(b"\0")[0].decode("latin1", "replace")


def main():
    lp = local_inst()
    if not lp:
        print("拿不到本地玩家")
        return
    print("本地玩家 0x%X" % lp)

    for off in (0x1662, 0x1668, 0x166C, 0x1670, 0x1678, 0x1680):
        b = rd(lp + off, 8)
        if not b:
            continue
        q, i32 = struct.unpack("<Q", b)[0], struct.unpack("<i", b[:4])[0]
        tag = ""
        if 0x10000 < q < 0x7FFFFFFFFFFF:
            tag = "  <- 像指针"
        print("  +0x%04X  qword=0x%-14X int32=%-12d%s" % (off, q, i32, tag))

    # 对每个像指针的值，尝试读它的模型路径
    print("\n候选指针的模型路径：")
    for off in (0x1662, 0x1668, 0x166C, 0x1670, 0x1678, 0x1680):
        b = rd(lp + off, 8)
        if not b:
            continue
        q = struct.unpack("<Q", b)[0]
        if not (0x10000 < q < 0x7FFFFFFFFFFF) or (q & 7):
            continue
        mb = rd(q + 0x30, 8)
        if not mb:
            continue
        mp = struct.unpack("<Q", mb)[0]
        if not (0x10000 < mp < 0x7FFFFFFFFFFF):
            continue
        s = cstr(mp)
        if s:
            print("  lp+0x%04X -> 0x%X : %s" % (off, q, s))

    # 也扫一下本地玩家前 0x3000 里所有指向 mdl/ 字符串的指针
    print("\n本地玩家结构里指向 mdl/ 字符串的指针（可能是物品引用）：")
    buf = rd(lp, 0x3000)
    if buf:
        seen = set()
        for off in range(0, len(buf) - 8, 8):
            q = struct.unpack_from("<Q", buf, off)[0]
            if not (0x10000 < q < 0x7FFFFFFFFFFF) or (q & 7):
                continue
            if q in seen:
                continue
            seen.add(q)
            s = cstr(q, 64)
            if s and "mdl/" in s:
                print("  +0x%04X -> 0x%X : %s" % (off, q, s))


if __name__ == "__main__":
    main()
