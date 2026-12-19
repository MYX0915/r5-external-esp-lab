"""find_viewsetup.py -- 在 ViewRender 对象里定位 CViewSetup（含 fov 字段）

思路：
    CViewSetup 里 camera origin、angles、fov 是挨着放的。
    我们已经能从实体读到精确的相机位置和视角，就拿这组值去 ViewRender 对象里
    搜索匹配的 float 三元组，命中后把附近 0x200 字节按 float 打出来，
    其中落在 20~130 之间的那个就是当前 FOV（开镜时应该明显更小）。
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


def rd(a, n):
    b = read_batch([(a, n)], timeout=1.0, tries=1)[0]
    return b if b and len(b) >= n else None


def base_and_cam():
    base = inst = 0
    try:
        for line in reversed(open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
                                  errors="replace").read().splitlines()):
            if not base and "mb=0x" in line:
                base = int(line.split("mb=0x")[1].split()[0], 16)
            if not inst and "local=0x" in line:
                v = int(line.split("local=0x")[1].split()[0], 16)
                if v:
                    inst = v
            if base and inst:
                break
    except OSError:
        pass
    cam = rd(inst + 0x1F78, 12) if inst else None
    ang = rd(inst + 0x25C8, 12) if inst else None
    return base, (struct.unpack("<3f", cam) if cam else None), \
        (struct.unpack("<3f", ang) if ang else None)


def main():
    base, cam, ang = base_and_cam()
    if not base or not cam:
        print("拿不到 base / 相机")
        return
    print("base=0x%X cam=(%.2f,%.2f,%.2f) ang=(%.2f,%.2f)" %
          (base, cam[0], cam[1], cam[2], ang[0], ang[1]))

    for ptr_off in (0x5267CC0, 0x5269E40, 0x5267CA8, 0x5267CB0):
        p = rd(base + ptr_off, 8)
        if not p:
            continue
        q = struct.unpack("<Q", p)[0]
        print(f"\n*(base+0x{ptr_off:X}) = 0x{q:X}")
        if not (0x10000 < q < 0x7FFFFFFFFFFF):
            continue
        blk = rd(q, 0x4000)
        if not blk:
            print("  块读不到")
            continue
        n = len(blk) // 4
        f = struct.unpack("<%df" % n, blk)
        hits = []
        for i in range(n - 3):
            x, y, z = f[i], f[i + 1], f[i + 2]
            if (abs(x - cam[0]) < 2.0 and abs(y - cam[1]) < 2.0 and
                    abs(z - cam[2]) < 2.0):
                hits.append(i)
        if not hits:
            print("  对象里没有匹配相机坐标的三元组")
            continue
        for i in hits[:3]:
            print(f"  命中偏移 +0x{i*4:04X}")
            lo = max(0, i - 8)
            hi = min(n, i + 24)
            for k in range(lo, hi):
                tag = ""
                if 20.0 <= abs(f[k]) <= 130.0:
                    tag = "   <== 像 FOV"
                mark = " <<" if k == i else ""
                print("    +0x%04X  %12.4f%s%s" % (k * 4, f[k], mark, tag))


if __name__ == "__main__":
    main()
