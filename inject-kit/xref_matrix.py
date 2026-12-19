"""xref_matrix.py -- 反查「哪些内存位置指向矩阵对象」

步骤：
  1) 取一个当前移动假人的 *(ent+0xF88)（那就是矩阵对象指针）
  2) scanptr <指针>  -> 列出所有含该指针的内存地址
  3) 那些地址所在的实体/结构，就是持有者
"""

import re
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch, send

KLOG = r"C:\ProgramData\kmaplog.txt"


def entities():
    """从 kmaplog 取 arr，扫实体表拿 (inst, hp, model_ptr)"""
    arr = 0
    for l in reversed(open(KLOG, encoding="utf-8", errors="replace").read().splitlines()):
        if "arr=0x" in l:
            arr = int(l.split("arr=0x")[1].split()[0], 16)
            break
    out = []
    for base in range(0, 65536 * 0x20, 0x10000):
        buf = read_batch([(arr + base, 0x10000)], timeout=1.0, tries=1)[0]
        if not buf:
            continue
        for off in range(0, len(buf) - 0x20, 0x20):
            q = struct.unpack_from("<Q", buf, off)[0]
            if not (0x10000 < q < 0x7FFFFFFFFFFF) or (q & 7):
                continue
            out.append(q)
    return out


def main():
    ents = entities()
    print("entities:", len(ents))
    # 找一个 *(0xF88) 有效的
    target = 0
    owner = 0
    for e in ents[:200]:
        b = read_batch([(e + 0xF88, 8)], timeout=0.3, tries=1)[0]
        if not b:
            continue
        p = struct.unpack("<Q", b)[0]
        if 0x10000 < p < 0x7FFFFFFFFFFF:
            target = p
            owner = e
            break
    if not target:
        print("没有实体的 0xF88 是有效指针")
        return
    print("owner ent 0x%X  ->  matrix obj 0x%X" % (owner, target))
    print("发送 scanptr 0x%X ..." % target)
    send("scanptr %X\r\n" % target)
    time.sleep(8)
    # 读输出
    try:
        txt = open(r"C:\ProgramData\sc_ptr.txt", encoding="utf-8",
                   errors="replace").read()
    except OSError:
        print("没有 sc_ptr.txt，看驱动日志")
        lines = open(KLOG, encoding="utf-8", errors="replace").read().splitlines()
        for l in lines[-10:]:
            print(" ", l)
        return
    print(txt[:1500])


if __name__ == "__main__":
    main()
