"""fovcap.py -- 抓本地玩家结构快照，用于开镜/不开镜差异对比

用法：
    python fovcap.py on      # 开镜时抓
    python fovcap.py off     # 不开镜时抓
    python fovcap.py diff    # 对比两份，找出变化明显且落在 FOV 合理区间的字段
"""

import math
import os
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

WINDOWS = [(0x0000, 0x1000), (0x1F00, 0x0800), (0x2500, 0x0800),
           (0x3000, 0x1000), (0x7F00, 0x0100)]
OUT = r"E:\Users\MYX\Desktop\test-game\inject-kit\fov_%s.bin"


def local_inst():
    try:
        for line in reversed(open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
                                  errors="replace").read().splitlines()):
            if "local=0x" in line:
                v = int(line.split("local=0x")[1].split()[0], 16)
                if v:
                    return v
    except OSError:
        pass
    return 0


def capture(tag):
    inst = local_inst()
    if not inst:
        print("拿不到本地玩家实例")
        return
    buf = bytearray()
    for base, ln in WINDOWS:
        b = read_batch([(inst + base, ln)], timeout=1.0, tries=1)[0]
        buf += b if b and len(b) == ln else b"\0" * ln
    with open(OUT % tag, "wb") as f:
        f.write(bytes(buf))
    print("已保存 fov_%s.bin（inst=0x%X，共 %d 字节）" % (tag, inst, len(buf)))


def diff():
    a = open(OUT % "on", "rb").read()
    b = open(OUT % "off", "rb").read()
    if len(a) != len(b):
        print("两份长度不一致")
        return
    n = len(a) // 4
    fa = struct.unpack("<%df" % n, a)
    fb = struct.unpack("<%df" % n, b)

    # 反推每段的世界偏移
    offs = []
    for base, ln in WINDOWS:
        for i in range(ln // 4):
            offs.append(base + i * 4)

    rows = []
    for i in range(n):
        x, y = fa[i], fb[i]
        if not (math.isfinite(x) and math.isfinite(y)):
            continue
        if abs(x) < 1e-3 or abs(y) < 1e-3:
            continue
        # 只关心 20~130 这种 FOV 量级
        if not (20.0 <= abs(y) <= 130.0 or 20.0 <= abs(x) <= 130.0):
            continue
        ratio = x / y if y else 0
        if 1.5 <= abs(ratio) <= 6.0 or 1 / 6.0 <= abs(ratio) <= 1 / 1.5:
            rows.append((abs(math.log(abs(ratio))) if ratio else 0,
                         offs[i], x, y, ratio))
    rows.sort(reverse=True)
    print("开镜 vs 不开镜 变化明显、量级像 FOV 的候选：")
    print("  偏移        开镜值    不开镜值   比值")
    for _, off, x, y, r in rows[:15]:
        print("  +0x%04X   %8.3f  %8.3f   %6.3f" % (off, x, y, r))
    if not rows:
        print("  没有（可能窗口没覆盖到，或该值不是浮点）")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
    elif sys.argv[1] == "diff":
        diff()
    else:
        capture(sys.argv[1])
