#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把 prop_survival 整对象(0x1610)里的每个指针都列出来，并判断目标块里有什么
（ASCII 字符串 / 模块 vtable / 地图量级坐标 / 坐标帧）。"""
import os, sys, struct, math
sys.path.insert(0, r'C:\Users\MYX\Desktop\test-game\inject-kit')
from chase2 import multi, readable_ptr, f32, u64
from find_frame2 import frames

CAM = (-7164.14, -220.48, 42.03)
DUMP = 'blobs'


def describe(b):
    if not b:
        return 'unreadable'
    tags = []
    txt = b[:48].split(b'\0')[0]
    if txt and all(32 <= c < 127 for c in txt) and len(txt) >= 6:
        tags.append('str=%r' % txt.decode('ascii'))
    if len(b) >= 8:
        v = u64(b, 0)
        if 0x7FF000000000 <= v < 0x800000000000:
            tags.append('vt/ptr=0x%X' % v)
        elif 0x10000 <= v < 0x00007FFFFFFF0000 and (v & 7) == 0:
            tags.append('heap=0x%X' % v)
    for mode in ('col4', 'tail', 'm12'):
        for o, t in frames(b, mode, big=300.0)[:2]:
            tags.append('frame(%s)@+0x%X t=(%.0f,%.0f,%.0f)' % (mode, o, t[0], t[1], t[2]))
    cnt = 0
    for o in range(0, len(b) - 12, 4):
        t = (f32(b, o), f32(b, o + 4), f32(b, o + 8))
        if t[0] == t[0] and abs(t[0]) > 1000 and abs(t[2]) < 500:
            if cnt < 2:
                tags.append('coord@+0x%X (%.0f,%.0f,%.0f)' % (o, *t))
            cnt += 1
    if cnt > 2:
        tags.append('coord x%d' % cnt)
    return '; '.join(tags) or 'noise'


if __name__ == '__main__':
    for path in ('blobs/full_1A0809CE0.bin', 'blobs/full_1A080B2F0.bin'):
        if not os.path.exists(path):
            print('缺 %s' % path); continue
        b = open(path, 'rb').read()
        print('\n=== %s (%d 字节) ===' % (path, len(b)))
        ptrs = [(o, u64(b, o)) for o in range(0, len(b) - 8, 8)
                if readable_ptr(u64(b, o))]
        print('内部指针 %d 个，逐个下钻判读：' % len(ptrs))
        segs = multi([(v, 0x300) for _, v in ptrs], tries=8)
        if not segs:
            print('  批量读取失败'); continue
        for (off, v), blk in zip(ptrs, segs):
            print('  ent+0x%04X -> 0x%-12X %s' % (off, v, describe(blk)))
