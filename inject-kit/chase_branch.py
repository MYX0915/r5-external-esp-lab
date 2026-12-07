#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""聚焦 0xFD0（studioHdr 链）与 0x48/0x100~0x120 三条支线，两跳内找世界变换。"""
import os, sys, struct, math
sys.path.insert(0, r'C:\Users\MYX\Desktop\test-game\inject-kit')
from chase2 import multi, readable_ptr, f32, u64, camera
from find_frame2 import frames
from ptr_map import describe

ENT = 0x1A0809CE0
ROOTS = [0x0FD0, 0x0048, 0x0100, 0x0108, 0x0110, 0x0120, 0x0F88, 0x03C8, 0x0A70, 0x0780]

if __name__ == '__main__':
    cam = camera() or (-7164.1, -220.5, 42.03)
    print('相机 =', cam)
    full = multi([(ENT, 0x1610)], tries=8)[0]
    base = {}
    for off in ROOTS:
        base[off] = u64(full, off)
        print('ent+0x%04X = 0x%X' % (off, base[off]))

    lvl1 = [(o, base[o]) for o in ROOTS if readable_ptr(base[o])]
    segs = multi([(v, 0x600) for _, v in lvl1], tries=8)
    lvl2 = []
    for (o, v), blk in zip(lvl1, segs):
        if not blk:
            print('  ent+0x%04X 0x%X 读失败' % (o, v)); continue
        fr = []
        for mode in ('col4', 'tail', 'm12'):
            fr += [('L1' + mode, o2, t) for o2, t in frames(blk, mode, big=300.0)]
        for tag, o2, t in fr[:4]:
            print('  ★ %s ent+0x%04X->0x%X +0x%X t=(%.1f,%.1f,%.1f) d=%.0f'
                  % (tag, o, v, o2, t[0], t[1], t[2], math.dist(t, cam)))
        for po in range(0, len(blk) - 8, 8):
            pv = u64(blk, po)
            if readable_ptr(pv):
                lvl2.append((o, v, po, pv))
    print('二跳指针 %d 个' % len(lvl2))
    hits = 0
    for i in range(0, len(lvl2), 48):
        grp = lvl2[i:i + 48]
        segs = multi([(pv, 0x300) for _, _, _, pv in grp], tries=8)
        if not segs:
            continue
        for (o, v, po, pv), blk in zip(grp, segs):
            if not blk:
                continue
            for mode in ('col4', 'tail', 'm12'):
                for o2, t in frames(blk, mode, big=300.0)[:2]:
                    d = math.dist(t, cam)
                    print('  ★ L2 ent+0x%04X->0x%X+0x%X->0x%X +0x%X %s t=(%.1f,%.1f,%.1f) d=%.0f'
                          % (o, v, po, pv, o2, mode, t[0], t[1], t[2], d))
                    hits += 1
    print('两跳合计命中 %d' % hits)
