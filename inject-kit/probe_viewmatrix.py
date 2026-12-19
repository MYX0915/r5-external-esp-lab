"""probe_viewmatrix.py -- 定位游戏的 ViewMatrix（含投影，开镜自动跟随）

思路：
    Apex 的 W2S 用的是一个 4x4 的 world->clip 矩阵，通常在 ViewRender 或
    ClientState 里。KDU 的记录是 *(base + 0x5269E40) + 0x11A390。
    我们这版末地址可能不同，所以把几个候选都读出来，用「投影自洽性」判真假：
      把相机位置往正前方偏 100 单位，投影结果应落在屏幕中心附近；
      把左右各偏 100 单位，应落在中心两侧且对称。

只读，安全。
"""

import math
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


def rd(a, n):
    b = read_batch([(a, n)], timeout=0.8, tries=1)[0]
    return b if b and len(b) >= n else None


def base_addr():
    try:
        for line in reversed(open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
                                  errors="replace").read().splitlines()):
            if "mb=0x" in line:
                return int(line.split("mb=0x")[1].split()[0], 16)
    except OSError:
        pass
    return 0


def local_cam(base):
    inst = 0
    for line in reversed(open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
                              errors="replace").read().splitlines()):
        if "local=0x" in line:
            v = int(line.split("local=0x")[1].split()[0], 16)
            if v:
                inst = v
                break
    if not inst:
        return None, None
    cam = rd(inst + 0x1F78, 12)
    ang = rd(inst + 0x25C8, 12)
    if not cam or not ang:
        return None, None
    return struct.unpack("<3f", cam), struct.unpack("<3f", ang)


def proj(m, w):
    """4x4 行主序：clip = w * m"""
    x, y, z = w
    cx = x * m[0] + y * m[1] + z * m[2] + m[3]
    cy = x * m[4] + y * m[5] + z * m[6] + m[7]
    cw = x * m[12] + y * m[13] + z * m[14] + m[15]
    if abs(cw) < 1e-6:
        return None
    return cx / cw, cy / cw


def main():
    base = base_addr()
    if not base:
        print("kmaplog 里没有 mb=，游戏没运行？")
        return
    cam, ang = local_cam(base)
    if not cam:
        print("拿不到本地玩家相机（进靶场再跑）")
        return
    print("base=0x%X cam=(%.0f,%.0f,%.0f) ang=(%.1f,%.1f)" %
          (base, cam[0], cam[1], cam[2], ang[0], ang[1]))

    cands = []
    # 直接偏移 + 经一层指针
    for off in (0x11A390, 0x11A3A0, 0x11A3B0):
        cands.append((f"base+0x{off:X}", base + off))
    for ptr_off in (0x5269E40, 0x5267CC0, 0x5267CA8):
        p = rd(base + ptr_off, 8)
        if p:
            q = struct.unpack("<Q", p)[0]
            if 0x10000 < q < 0x7FFFFFFFFFFF:
                cands.append((f"*(base+0x{ptr_off:X})+0x11A390", q + 0x11A390))

    yaw = math.radians(ang[1])
    fwd = (math.cos(yaw), math.sin(yaw), 0.0)
    right = (math.sin(yaw), -math.cos(yaw), 0.0)

    for name, addr in cands:
        b = rd(addr, 64)
        if not b:
            print(f"\n{name}: 读不到")
            continue
        m = struct.unpack("<16f", b)
        if not all(math.isfinite(v) and abs(v) < 1e6 for v in m):
            print(f"\n{name}: 不像矩阵（含异常值）")
            continue
        pts = {
            "中心": (cam[0] + fwd[0] * 100, cam[1] + fwd[1] * 100, cam[2]),
            "左偏": (cam[0] + fwd[0] * 100 - right[0] * 100,
                     cam[1] + fwd[1] * 100 - right[1] * 100, cam[2]),
            "右偏": (cam[0] + fwd[0] * 100 + right[0] * 100,
                     cam[1] + fwd[1] * 100 + right[1] * 100, cam[2]),
        }
        res = {k: proj(m, v) for k, v in pts.items()}
        ok = all(r is not None for r in res.values())
        sym = ""
        if ok:
            sym = "  中心x=%.3f 左x=%.3f 右x=%.3f" % (
                res["中心"][0], res["左偏"][0], res["右偏"][0])
        print(f"\n{name} @0x{addr:X}: {sym}")
        print("   " + ", ".join("%.3f" % v for v in m))


if __name__ == "__main__":
    main()
