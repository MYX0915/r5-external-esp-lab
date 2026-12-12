"""fovfind.py -- 在两份快照里找「像 FOV」的字段

已知：不开镜时我们拟合出的水平 FOV = 106.1，垂直约 70.5。
开镜后应显著变小（通常 30~50）。所以：
  1) 在 off 快照里找 95~115 之间、和 62~78 之间的浮点
  2) 打印同一偏移在 on 快照里的值
比值明显（<0.8）的那个就是 FOV 字段。
"""

import math
import struct

WINDOWS = [(0x0000, 0x1000), (0x1F00, 0x0800), (0x2500, 0x0800),
           (0x3000, 0x1000), (0x7F00, 0x0100)]
OUT = r"E:\Users\MYX\Desktop\test-game\inject-kit\fov_%s.bin"


def load(tag):
    raw = open(OUT % tag, "rb").read()
    n = len(raw) // 4
    f = struct.unpack("<%df" % n, raw)
    offs = []
    for base, ln in WINDOWS:
        for i in range(ln // 4):
            offs.append(base + i * 4)
    return dict(zip(offs, f))


def main():
    off = load("off")
    on = load("on")

    print("在「不开镜」快照里找 FOV 候选：")
    print("  偏移      不开镜   （开镜）  比值")
    hits = []
    for o, v in off.items():
        if not math.isfinite(v):
            continue
        av = abs(v)
        if (95.0 <= av <= 115.0) or (62.0 <= av <= 78.0):
            w = on.get(o)
            if w is None or not math.isfinite(w) or abs(w) < 1e-6:
                continue
            r = w / v
            hits.append((abs(1 - r), o, v, w, r))
    hits.sort(reverse=True)
    for _, o, v, w, r in hits[:20]:
        flag = "  <= 很像 FOV" if r < 0.75 else ""
        print("  +0x%04X  %8.3f  %8.3f  %6.3f%s" % (o, v, w, r, flag))
    if not hits:
        print("  没找到（可能 FOV 不在这些窗口里，或存的是弧度/整数）")


if __name__ == "__main__":
    main()
