"""viewsnap.py -- 抓 CViewSetup 区域，用于开镜/不开镜对比

    python viewsnap.py on / off / diff
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

VTABLE_OFF = 0x5269E40
REGION = 0x00D0
SPAN = 0x0140
OUT = r"E:\Users\MYX\Desktop\test-game\inject-kit\view_%s.bin"


def rd(a, n):
    b = read_batch([(a, n)], timeout=1.0, tries=1)[0]
    return b if b and len(b) >= n else None


def base_addr():
    for line in reversed(open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
                              errors="replace").read().splitlines()):
        if "mb=0x" in line:
            return int(line.split("mb=0x")[1].split()[0], 16)
    return 0


def capture(tag):
    base = base_addr()
    if not base:
        print("没有 base")
        return
    p = rd(base + VTABLE_OFF, 8)
    if not p:
        print("读不到指针")
        return
    q = struct.unpack("<Q", p)[0]
    blk = rd(q + REGION, SPAN)
    if not blk:
        print("读不到 CViewSetup")
        return
    open(OUT % tag, "wb").write(blk)
    f = struct.unpack("<%df" % (len(blk) // 4), blk)
    print("已保存 view_%s.bin  obj=0x%X" % (tag, q))
    for i in range(0, min(len(f), 24)):
        print("   +0x%04X %12.4f" % (REGION + i * 4, f[i]))


def diff():
    a = open(OUT % "on", "rb").read()
    b = open(OUT % "off", "rb").read()
    fa = struct.unpack("<%df" % (len(a) // 4), a)
    fb = struct.unpack("<%df" % (len(b) // 4), b)
    print("CViewSetup 开镜 vs 不开镜：")
    print("   偏移         开镜      不开镜     比值")
    for i in range(min(len(fa), len(fb))):
        x, y = fa[i], fb[i]
        if x == y:
            continue
        if abs(y) < 1e-6:
            continue
        r = x / y
        print("   +0x%04X  %10.4f %10.4f  %7.4f%s" %
              (REGION + i * 4, x, y, r,
               "   <= 比值像缩放" if 0.2 < abs(r) < 0.85 else ""))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
    elif sys.argv[1] == "diff":
        diff()
    else:
        capture(sys.argv[1])
