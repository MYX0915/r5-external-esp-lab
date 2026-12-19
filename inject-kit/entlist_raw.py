"""entlist_raw.py -- 直接遍历 cl_entitylist，打印原始条目

目的：确认「死亡箱 / 地面物品」到底是
  (a) 不在实体表里，还是
  (b) 在表里但被我们的分类逻辑过滤掉了。

做法：读 EntityList 基址（kmaplog 的 arr=0x...），按 0x20 步长遍历，
      对每个非空条目读：
        - 实体指针
        - +0x478 的 signifier 字符串（类名）
        - +0x7830 的坐标（离相机多远）
      打印离相机最近的 25 条。
"""

import math
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

STRIDE = 0x20
MAXSLOT = 65536
CHUNK = 0x10000          # 一次读 64KB（2048 条）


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


def cstr(q, n=48):
    s = rd(q, n)
    if not s:
        return None
    t = s.split(b"\0")[0].decode("latin1", "replace")
    return "".join(c if 32 <= ord(c) < 127 else "?" for c in t)


def main():
    arr, cam = arr_and_cam()
    if not arr or not cam:
        print("拿不到 EntityList 基址或相机")
        return
    print("EntityList 0x%X  相机 (%.0f,%.0f,%.0f)" % (arr, cam[0], cam[1], cam[2]))

    rows = []
    total = 0
    for base in range(0, MAXSLOT * STRIDE, CHUNK):
        buf = rd(arr + base, CHUNK)
        if not buf:
            continue
        for off in range(0, CHUNK - STRIDE, STRIDE):
            q = struct.unpack_from("<Q", buf, off)[0]
            if not (0x10000 < q < 0x7FFFFFFFFFFF) or (q & 7):
                continue
            total += 1
            rows.append((base + off, q))

    print("非空实体指针 %d 个" % total)

    # 取坐标与类名，按距离排序
    out = []
    for slot, inst in rows:
        p = rd(inst + 0x7830, 12)
        if not p:
            continue
        x, y, z = struct.unpack("<3f", p)
        if not all(math.isfinite(v) and abs(v) < 60000 for v in (x, y, z)):
            continue
        if abs(x) < 1 and abs(y) < 1:
            continue
        d = math.dist((x, y, z), cam) / 39.37
        out.append((d, slot, inst, x, y, z))
    out.sort()

    print("\n离相机最近的 25 个实体：")
    print("  距离    槽位     实例地址     类名            坐标")
    for d, slot, inst, x, y, z in out[:25]:
        sp = rd(inst + 0x478, 8)
        nm = ""
        if sp:
            sm = struct.unpack("<Q", sp)[0]
            if 0x10000 < sm < 0x7FFFFFFFFFFF:
                nm = cstr(sm, 40) or ""
        print("  %5.1fm  0x%05X  0x%-11X %-15s (%.0f,%.0f,%.0f)" %
              (d, slot // STRIDE, inst, nm, x, y, z))


if __name__ == "__main__":
    main()
