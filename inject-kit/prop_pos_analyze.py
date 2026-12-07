#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""分析 prop_pos_probe.py 抓到的内存块：找世界坐标三元组。"""
import struct, sys, os, itertools

def load(p):
    with open(p, 'rb') as f:
        return f.read()

def f32(b, i):
    return struct.unpack_from('<f', b, i)[0]

def u32(b, i):
    return struct.unpack_from('<I', b, i)[0]

def show(blob, off, n=4, tag=''):
    vals = ' '.join('%+.2f' % f32(blob, off + 4 * k) if off + 4 * k + 4 <= len(blob) else '--'
                    for k in range(n))
    print('  %-18s +0x%04X : %s' % (tag, off, vals))

def plausible(x, y, z):
    return all(v == v and abs(v) < 60000.0 for v in (x, y, z))

def triples(blob, minabs=200.0):
    out = {}
    for o in range(0, len(blob) - 8, 4):
        t = (f32(blob, o), f32(blob, o + 4), f32(blob, o + 8))
        if not plausible(*t):
            continue
        out[o] = t
    return out

if __name__ == '__main__':
    blobs = {}
    for p in sorted(os.listdir('blobs')):
        blobs[p.split('_')[0]] = load(os.path.join('blobs', p))

    L = blobs.get('local')
    print('=== 本地玩家 0x2904C0F0 关键偏移 ===')
    for off, tag in [(0x1F78, 'camera_origin'), (0x1F84, 'viewangle'), (0x978, '0x978'),
                     (0x170, 'm_vecAbsOrigin'), (0x178, 'm_localOrigin'), (0x18, 'DT m_localOrigin')]:
        show(L, off, 3, tag)

    # 找候选：跨度像世界坐标（X 绝对值大）的三元组
    cand = {}
    for name, b in blobs.items():
        t = triples(b)
        cand[name] = {o: v for o, v in t.items()
                      if abs(v[0]) > 200.0 and abs(v[2]) < 2000.0}
        print('\n=== %s : 候选三元组 %d 个 ===' % (name, len(cand[name])))
        for o, v in list(cand[name].items())[:40]:
            print('  +0x%04X  (%9.2f, %9.2f, %9.2f)  跨距=%.1f' % (o, v[0], v[1], v[2],
                  max(abs(v[0]), abs(v[1]), abs(v[2]))))

    # 两个道具在同一偏移都有候选 => 强候选
    if 'propA' in cand and 'propB' in cand:
        common = set(cand['propA']) & set(cand['propB'])
        print('\n=== 两个道具共有的候选偏移 %d 个 ===' % len(common))
        for o in sorted(common):
            a, b = cand['propA'][o], cand['propB'][o]
            d = ((a[0]-b[0])**2 + (a[1]-b[1])**2 + (a[2]-b[2])**2) ** 0.5
            print('  +0x%04X  A=(%9.2f,%9.2f,%9.2f) B=(%9.2f,%9.2f,%9.2f)  |AB|=%.2f' %
                  (o, a[0], a[1], a[2], b[0], b[1], b[2], d))
