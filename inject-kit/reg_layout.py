#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""解析 0x124E0000 区域结构：找「实体指针 -> 世界坐标」的记录布局。"""
import struct, os, math

BLOB = os.path.join('blobs', 'reg_124E0000.bin')
BASE = 0x124E0000
CAM = (-7165.03, -221.49, 42.03)
PROP = 0x1A0809CE0


def u64(b, i):
    return struct.unpack_from('<Q', b, i)[0]


def u32(b, i):
    return struct.unpack_from('<I', b, i)[0]


def f32(b, i):
    return struct.unpack_from('<f', b, i)[0]


def is_ent(v):
    return 0x1A0000000 <= v < 0x1B0000000 and (v & 0xF) == 0


def world(t):
    return t[0] == t[0] and abs(t[0]) > 300 and abs(t[0]) < 30000 and -500 < t[2] < 500


if __name__ == '__main__':
    b = open(BLOB, 'rb').read()
    print('blob 0x%X..0x%X  %d bytes' % (BASE, BASE + len(b), len(b)))

    ents = [(o, u64(b, o)) for o in range(0, len(b) - 8, 8) if is_ent(u64(b, o))]
    print('实体指针 qword: %d 个' % len(ents))
    tgt = [o for o, v in ents if v == PROP]
    print('目标实体指针位置: %s' % [hex(BASE + o) for o in tgt])

    # 每个实体指针附近 ±0x60 内是否有世界坐标三元组
    print('\n=== 实体指针 ±0x60 内的世界坐标三元组 ===')
    for o, v in ents[:60]:
        around = []
        for d in range(-0x60, 0x60, 4):
            p = o + d
            if p < 0 or p + 12 > len(b):
                continue
            t = (f32(b, p), f32(b, p + 4), f32(b, p + 8))
            if world(t):
                dc = math.sqrt(sum((t[k] - CAM[k]) ** 2 for k in range(3)))
                if dc < 400:
                    around.append((d, t, dc))
        if around:
            print('  ptr@0x%X = 0x%X' % (BASE + o, v))
            for d, t, dc in around:
                print('     %+5d  (%9.2f,%9.2f,%9.2f)  离相机 %.0f' % (d, t[0], t[1], t[2], dc))

    # 直接列出所有「地面高度」坐标三元组
    print('\n=== 全部 z∈[-40,20] 且 |x|>1000 的坐标三元组（最多 40 条）===')
    n = 0
    for o in range(0, len(b) - 12, 4):
        t = (f32(b, o), f32(b, o + 4), f32(b, o + 8))
        if t[0] != t[0] or abs(t[0]) < 1000 or not (-40 < t[2] < 20):
            continue
        print('  0x%X  (%9.2f,%9.2f,%9.2f)' % (BASE + o, *t))
        n += 1
        if n >= 40:
            break
