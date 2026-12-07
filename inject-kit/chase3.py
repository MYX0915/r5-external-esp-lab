#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
chase3.py
  ① 先验证 cframe 检测器：在本地玩家内存块里找相机坐标帧（应命中）
  ② 再对 prop_survival 做「整对象 0x1610」指针扩散下钻（上一版只读了 0x600，漏了 0x600~0x1610）
"""
import os, sys, struct, math, glob

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from chase2 import multi, find_cframes, readable_ptr, f32, u64, camera, get_props

CAM = None
L_BLOB = 'blobs/local_2904C0F0.bin'
PROP_BLOBS = sorted(glob.glob('blobs/propA_*.bin'))


def validate():
    print('=== ① 检测器验证：本地玩家内存块 ===')
    b = open(L_BLOB, 'rb').read()
    # 相机位置（+0x1F78）附近的 48 字节应该构成 view/camera 帧
    near = [o for o in range(0, len(b) - 48, 4)
            if abs(f32(b, o) - CAM[0]) < 1.0 and abs(f32(b, o + 4) - CAM[1]) < 1.0]
    print('  含相机坐标的三元组偏移: %s' % [hex(o) for o in near[:6]])
    hits = find_cframes(b, big=500.0)
    print('  全块 cframe 命中 %d' % len(hits))
    for o, t in hits[:6]:
        d = math.dist(t, CAM)
        print('    +0x%04X t=(%.2f, %.2f, %.2f) 离相机 %.1f' % (o, t[0], t[1], t[2], d))
    # 放宽：允许 ±5% 正交性误差
    loose = []
    for o in range(0, len(b) - 48, 4):
        m = [f32(b, o + 4 * k) for k in range(12)]
        if any(v != v or abs(v) > 1e6 for v in m):
            continue
        ls = [math.sqrt(sum(v * v for v in m[3 * r:3 * r + 3])) for r in range(3)]
        if all(abs(l - 1) < 0.06 for l in ls) and max(abs(v) for v in m[9:12]) > 500:
            loose.append((o, m[9:12]))
    print('  放宽后命中 %d: %s' % (len(loose), [(hex(o), tuple(round(v, 1) for v in t)) for o, t in loose[:5]]))


def chase_full(ent, cam, dump_dir='blobs'):
    print('\n=== ② 0x%X 整对象指针扩散 ===' % ent)
    CH = 0x1610
    segs = multi([(ent, CH)], tries=8)
    if not segs or not segs[0]:
        print('  实体读取失败')
        return []
    blk = segs[0]
    open(os.path.join(dump_dir, 'full_%X.bin' % ent), 'wb').write(blk)
    ptrs = []
    for o in range(0, len(blk) - 8, 8):
        v = u64(blk, o)
        if readable_ptr(v) and not (ent <= v < ent + 0x1610):
            ptrs.append((o, v))
    print('  实体内部指针 %d 个' % len(ptrs))
    hits = []
    CH2 = 0x800
    for i in range(0, len(ptrs), 48):
        grp = ptrs[i:i + 48]
        segs = multi([(v, CH2) for _, v in grp], tries=8)
        if not segs:
            print('    组 %d 读取失败' % i)
            continue
        for (off, v), b2 in zip(grp, segs):
            if not b2:
                continue
            open(os.path.join(dump_dir, 'p_%X_%X.bin' % (ent, v)), 'wb').write(b2)
            for co, t in find_cframes(b2, big=300.0):
                d = math.dist(t, cam)
                print('  ★ ent+0x%03X -> 0x%X +0x%03X  t=(%.1f,%.1f,%.1f) 离相机 %.0f'
                      % (off, v, co, t[0], t[1], t[2], d))
                hits.append((off, v, co, t, d))
    print('  该实体命中 %d' % len(hits))
    return hits


if __name__ == '__main__':
    CAM = camera() or (-7165.03, -221.49, 42.03)
    print('相机 = %s' % (CAM,))
    validate()
    props = get_props(2)
    allh = []
    for e in props:
        allh += chase_full(e, CAM)
    print('\n合计命中 %d' % len(allh))
