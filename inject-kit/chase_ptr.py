#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""沿道具实体内部指针下钻一层，找带世界平移量的坐标帧矩阵（= 真正的位置来源）。"""
import struct, sys, os, math
sys.path.insert(0, r'C:\Users\MYX\Desktop\test-game\inject-kit')
from prop_pos_probe import rdm
from claims_check import multi as _multi
from find_cframe import mats, f32, CAM
import time


def multi(pairs, tries=6):
    """允许个别段读取失败（长度 0）的宽松版本"""
    from prop_pos_probe import send, read_rd, _mtime, RD
    cmd = 'rdm %d ' % len(pairs) + ' '.join('0x%X %d' % (a, l) for a, l in pairs)
    for _ in range(tries):
        t0 = _mtime(RD)
        if not send(cmd):
            time.sleep(0.2)
            continue
        for _ in range(40):
            time.sleep(0.06)
            if _mtime(RD) == t0:
                continue
            segs = read_rd()
            if segs and len(segs) == len(pairs):
                return segs
        time.sleep(0.2)
    return None

PROP = 0x1A0809CE0
BLOB = os.path.join('blobs', 'propA_1A0809CE0.bin')


def q(b, i):
    return struct.unpack_from('<Q', b, i)[0]


def looks_heap(v):
    return 0x10000 <= v < 0x00007FFFFFFF0000 and (v & 0xF) == 0


if __name__ == '__main__':
    head = open(BLOB, 'rb').read()
    cands = []
    for off in range(0, 0x480, 8):
        v = q(head, off)
        if looks_heap(v):
            cands.append((off, v))
    print('实体头部可疑指针 %d 个' % len(cands))

    CH = 0x200
    found = 0
    for base_i in range(0, len(cands), 100):
        group = cands[base_i:base_i + 100]
        segs = multi([(v, CH) for _, v in group], tries=6)
        if not segs:
            print('  第 %d 组读取失败' % base_i)
            continue
        for (off, v), seg in zip(group, segs):
            if len(seg) < CH:
                continue
            for mo, mm in mats(seg):
                t = mm[9:12]
                if max(abs(x) for x in t) > 500.0:
                    d = math.sqrt(sum((t[k] - CAM[k]) ** 2 for k in range(3)))
                    print('  ent+0x%03X -> 0x%X +0x%03X  t=(%9.2f,%9.2f,%9.2f)  离相机 %.0f' %
                          (off, v, mo, t[0], t[1], t[2], d))
                    found += 1
    print('带世界平移的坐标帧: %d 个' % found)
