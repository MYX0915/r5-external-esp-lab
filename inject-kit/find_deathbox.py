"""find_deathbox.py -- 遍历实体表，按模型路径找死亡箱

用途：
  1) 确认死亡箱到底在不在 cl_entitylist
  2) 找到它在哪个槽位、模型名是什么
  3) 顺便统计各模型的实体数量，看这张表里都有什么
"""

import struct
import sys
from collections import Counter

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

STRIDE = 0x20
MAXSLOT = 65536
CHUNK = 0x10000
KEY = ("deathbox", "death_box", "loot_bin", "survival", "mp_weapon", "loot")


def rd(a, n):
    b = read_batch([(a, n)], timeout=1.0, tries=1)[0]
    return b if b and len(b) == n else None


def arr_addr():
    for line in reversed(open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
                              errors="replace").read().splitlines()):
        if "arr=0x" in line:
            return int(line.split("arr=0x")[1].split()[0], 16)
    return 0


def cstr(q, n=80):
    s = rd(q, n)
    if not s:
        return None
    t = s.split(b"\0")[0].decode("latin1", "replace")
    return "".join(c if 32 <= ord(c) < 127 else "?" for c in t)


def main():
    arr = arr_addr()
    if not arr:
        print("拿不到 EntityList")
        return
    print("EntityList 0x%X" % arr)

    cache = {}
    hits = []
    kinds = Counter()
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
            mp = rd(q + 0x30, 8)
            if not mp:
                continue
            mptr = struct.unpack("<Q", mp)[0]
            if not (0x10000 < mptr < 0x7FFFFFFFFFFF):
                continue
            path = cache.get(mptr)
            if path is None:
                path = cstr(mptr, 80) or ""
                cache[mptr] = path
            if not path:
                continue
            kinds[path] += 1
            if any(k in path for k in KEY):
                hits.append((base + off, q, path))

    print("实体 %d，唯一模型 %d 个" % (total, len(kinds)))
    print("\n含关键字的实体 %d 个（前 20）：" % len(hits))
    for slot, inst, path in hits[:20]:
        print("  槽 0x%05X  0x%-11X %s" % (slot // STRIDE, inst, path))

    print("\n模型出现次数前 15：")
    for path, n in kinds.most_common(15):
        print("  %4d  %s" % (n, path))


if __name__ == "__main__":
    main()
