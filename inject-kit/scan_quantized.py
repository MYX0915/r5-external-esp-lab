#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""扫描实体内存的整型 / 定点 / 半精度形态，看世界坐标是不是被量化存储。"""
import struct, os, math, sys

CAM = None
BLOB = os.path.join('blobs', 'propA_1A0809CE0.bin')


def f32(b, i):
    return struct.unpack_from('<f', b, i)[0]


def i32(b, i):
    return struct.unpack_from('<i', b, i)[0]


def u16(b, i):
    return struct.unpack_from('<H', b, i)[0]


def i16(b, i):
    return struct.unpack_from('<h', b, i)[0]


def near(t, cam, r):
    return math.sqrt(sum((t[k] - cam[k]) ** 2 for k in range(3))) < r


if __name__ == '__main__':
    cam = (-7165.03, -221.49, 42.03)
    b = open(BLOB, 'rb').read()
    print('blob %d bytes' % len(b))

    print('\n=== int32 定点（除以 2^n）候选 ===')
    found = 0
    for o in range(0, len(b) - 12, 4):
        base = [i32(b, o), i32(b, o + 4), i32(b, o + 8)]
        if any(abs(v) > 3000000 for v in base):
            continue
        for sh in (0, 1, 2, 3, 4, 5, 6):
            t = tuple(v / float(1 << sh) for v in base)
            if abs(t[0]) > 500 and near(t, cam, 6000):
                print('  +0x%04X >>%d  (%9.2f, %9.2f, %9.2f)  raw=%s' % (o, sh, t[0], t[1], t[2], base))
                found += 1
                break
    print('  int32 命中 %d' % found)

    print('\n=== int16 定点候选 ===')
    found = 0
    for o in range(0, len(b) - 6, 2):
        base = [i16(b, o), i16(b, o + 2), i16(b, o + 4)]
        for sh in (0, 1, 2, 3):
            t = tuple(v / float(1 << sh) for v in base)
            if abs(t[0]) < 500:
                continue
            if near(t, cam, 800):
                print('  +0x%04X /%d  (%9.2f, %9.2f, %9.2f)' % (o, 1 << sh, t[0], t[1], t[2]))
                found += 1
    print('  int16 命中 %d' % found)

    print('\n=== 近相机 float 三元组（半径 1500）===')
    for o in range(0, len(b) - 12, 4):
        t = (f32(b, o), f32(b, o + 4), f32(b, o + 8))
        if any(v != v or abs(v) > 60000 for v in t):
            continue
        if abs(t[0]) > 300 and near(t, cam, 1500):
            print('  +0x%04X  (%9.2f, %9.2f, %9.2f)  d=%.0f' % (o, *t, near(t, cam, 1e9) and math.dist(t, cam)))
