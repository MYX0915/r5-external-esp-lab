#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""在道具实体内存里找「坐标帧」(3x4 矩阵: 9 个正交单位向量 + 3 个平移)，定位世界坐标。"""
import struct, sys, os, math

def load(p):
    with open(p, 'rb') as f:
        return f.read()

def f32(b, i):
    return struct.unpack_from('<f', b, i)[0]

def mats(blob, tol=0.02):
    out = []
    for o in range(0, len(blob) - 48, 4):
        m = [f32(blob, o + 4 * k) for k in range(12)]
        if any(v != v or abs(v) > 100000.0 for v in m):
            continue
        ax, ay, az = m[0:3], m[3:6], m[6:9]
        la = math.sqrt(sum(v * v for v in ax))
        lb = math.sqrt(sum(v * v for v in ay))
        lc = math.sqrt(sum(v * v for v in az))
        if not (abs(la - 1) < tol and abs(lb - 1) < tol and abs(lc - 1) < tol):
            continue
        dot = lambda p, q: sum(a * b for a, b in zip(p, q))
        if abs(dot(ax, ay)) > tol or abs(dot(ax, az)) > tol or abs(dot(ay, az)) > tol:
            continue
        out.append((o, m))
    return out

def triples_near(blob, cx, cy, cz, r=4000.0):
    out = []
    for o in range(0, len(blob) - 12, 4):
        t = (f32(blob, o), f32(blob, o + 4), f32(blob, o + 8))
        if any(v != v or abs(v) > 60000.0 for v in t):
            continue
        d = math.sqrt((t[0]-cx)**2 + (t[1]-cy)**2 + (t[2]-cz)**2)
        out.append((d, o, t))
    out.sort()
    return out[:25]

CAM = (-7127.62, -206.25, 42.05)

if __name__ == '__main__':
    for name in ('propA', 'propB'):
        p = [f for f in os.listdir('blobs') if f.startswith(name)][0]
        b = load(os.path.join('blobs', p))
        print('=== %s (%s) ===' % (name, p))
        m = mats(b)
        print('  坐标帧候选: %d' % len(m))
        for o, mm in m[:12]:
            print('   +0x%04X  t=(%9.2f,%9.2f,%9.2f)  rows=%s' %
                  (o, mm[9], mm[10], mm[11],
                   ' '.join('[%+.2f %+.2f %+.2f]' % tuple(mm[3 * r:3 * r + 3]) for r in range(3))))
        print('  离相机最近的浮点三元组:')
        for d, o, t in triples_near(b, *CAM)[:10]:
            print('   +0x%04X  d=%8.1f  (%9.2f, %9.2f, %9.2f)' % (o, d, *t))
