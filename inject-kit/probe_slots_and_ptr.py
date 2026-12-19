"""probe_slots_and_ptr.py -- 两件事同时做：
  A) 扫本地玩家渲染对象的 9 个候选槽，判断哪些是合法 3x4 矩阵
  B) 看对象 +0x000 那个指针指向什么
"""
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

KLOG = r"C:\ProgramData\kmaplog.txt"
SLOTS = [0x0, 0x20, 0x40, 0xA0, 0xE0, 0x140, 0x190, 0x1E0,
         0x230, 0x270, 0x320, 0x370, 0x3C0, 0x410, 0x460,
         0x4B0, 0x500, 0x550, 0x5A0, 0x5F0]


def get_local():
    arr = local = 0
    for l in reversed(open(KLOG, encoding="utf-8", errors="replace").read().splitlines()):
        if "arr=0x" in l and not arr:
            arr = int(l.split("arr=0x")[1].split()[0], 16)
        if "local=0x" in l and not local:
            v = int(l.split("local=0x")[1].split()[0], 16)
            if v:
                local = v
        if arr and local:
            break
    return arr, local


def norm(v):
    return (v[0] ** 2 + v[1] ** 2 + v[2] ** 2) ** 0.5


def main():
    arr, local = get_local()
    print("arr=0x%X  local=0x%X" % (arr, local))
    if not local:
        print("没有 local")
        return
    b = read_batch([(local + 0xF88, 8)], timeout=0.6, tries=1)[0]
    p = struct.unpack("<Q", b)[0] if b else 0
    print("*(local+0xF88) = 0x%X" % p)
    if not p:
        return

    print("\n=== A) 候选槽扫描（单位正交 + 平移合理 才算矩阵）===")
    for slot in SLOTS:
        m = read_batch([(p + slot, 48)], timeout=0.4, tries=1)[0]
        if not m:
            continue
        f = struct.unpack("<12f", m)
        r0, r1, r2 = f[0:3], f[4:7], f[8:11]
        ok = (all(abs(x) < 1e5 for x in f)
              and abs(norm(r0) - 1) < 0.08
              and abs(norm(r1) - 1) < 0.08
              and abs(norm(r2) - 1) < 0.08)
        if ok:
            print("  MAT slot=0x%03X  T=(%.1f, %.1f, %.1f)  row0=(%.2f,%.2f,%.2f)"
                  % (slot, f[3], f[7], f[11], f[0], f[1], f[2]))

    print("\n=== B) 对象 +0x000 的指针 ===")
    q = read_batch([(p, 16)], timeout=0.4, tries=1)[0]
    if q:
        v0, v1 = struct.unpack("<2Q", q)
        print("  +0x000 = 0x%X   +0x008 = 0x%X" % (v0, v1))
        if 0x10000 < v0 < 0x7FFFFFFFFFFF:
            h = read_batch([(v0, 0x80)], timeout=0.5, tries=1)[0]
            if h:
                print("  -> 指向对象的前 0x80 字节：")
                for i in range(0, 0x80, 0x10):
                    print("     +0x%02X  %s" % (i, " ".join("%02X" % x for x in h[i:i + 16])))
                fl = struct.unpack("<8f", h[:32])
                print("     前 8 个 float: " + ", ".join("%.2f" % x for x in fl))
            else:
                print("  -> 读不到")


if __name__ == "__main__":
    main()
