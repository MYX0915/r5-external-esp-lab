#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
find_frame2.py -- 用两种可能的矩阵布局找相机坐标帧，验证检测器；再用正确布局扫道具与指针目标。

布局
  A) 3x4 行主序 + 平移在每行第 4 列： [r0 r1 r2 tx][u0 u1 u2 ty][f0 f1 f2 tz]   ← Apex 相机矩阵形态
  B) 3x3 旋转 + 紧跟 3 个平移
  C) 4x4 行主序（平移在 m12,m13,m14）
"""
import os, sys, struct, math

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from chase2 import multi, readable_ptr, f32, u64, camera
from prop_pos_probe import rdm

LOCAL = 0x2904C0F0
OFF_CAM = 0x1F78


def unit(v, tol=0.06):
    l = math.sqrt(sum(x * x for x in v))
    return l, abs(l - 1.0) <= tol


def frames(b, trans_at, big=300.0, tol=0.06):
    """trans_at: 'col4' | 'tail' | 'm12'"""
    out = []
    step = 48 if trans_at != 'm12' else 64
    for o in range(0, len(b) - step, 4):
        m = [f32(b, o + 4 * k) for k in range(step // 4)]
        if any(v != v or abs(v) > 1e6 for v in m):
            continue
        if trans_at == 'col4':
            rows = [m[0:3], m[4:7], m[8:11]]
            t = (m[3], m[7], m[11])
        elif trans_at == 'tail':
            rows = [m[0:3], m[3:6], m[6:9]]
            t = (m[9], m[10], m[11])
        else:
            rows = [m[0:3], m[4:7], m[8:11], m[12:15]]
            t = (m[12], m[13], m[14])
        ok = True
        for r in rows[:3]:
            _, good = unit(r, tol)
            if not good:
                ok = False
                break
        if not ok:
            continue
        if max(abs(v) for v in t) < big:
            continue
        out.append((o, t))
    return out


if __name__ == '__main__':
    cam = camera()
    print('相机 =', cam)
    segs = multi([(LOCAL, 0x2000)], tries=8)
    b = segs[0] if segs else None
    if not b:
        print('本地实体读取失败'); sys.exit(1)
    open('blobs/local_fresh.bin', 'wb').write(b)
    print('本地块 %d 字节' % len(b))

    for mode in ('col4', 'tail', 'm12'):
        fr = frames(b, mode)
        near = [(o, t) for o, t in fr if math.dist(t, cam) < 500]
        print('  布局 %-5s 命中 %-3d 其中离相机<500 的 %d' % (mode, len(fr), len(near)))
        for o, t in near[:4]:
            print('     +0x%04X t=(%.2f, %.2f, %.2f) d=%.1f' % (o, t[0], t[1], t[2], math.dist(t, cam)))
