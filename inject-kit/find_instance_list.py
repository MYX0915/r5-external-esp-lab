#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""0x439EFE80 疑似全局场景/渲染上下文：找 per-frame 实例变换数组（每实例一个 cframe）。"""
import os, sys, struct, math, collections
sys.path.insert(0, r'C:\Users\MYX\Desktop\test-game\inject-kit')
from chase2 import readable_ptr, f32, u64
from prop_pos_probe import rdm
from find_frame2 import frames

GLOBAL = 0x439EFE80
SIZE = 0x20000
CAM = (-7164.14, -220.48, 42.03)


def dump_region(addr, size, chunk=0x10000):
    out = b''
    for off in range(0, size, chunk):
        b = rdm(addr + off, chunk)
        if not b:
            return out
        out += b
    return out


if __name__ == '__main__':
    cam = rdm(0x2904C0F0 + 0x1F78, 12)
    if cam:
        CAM = (f32(cam, 0), f32(cam, 4), f32(cam, 8))
    print('相机 = (%.2f, %.2f, %.2f)' % CAM)

    blob = dump_region(GLOBAL, SIZE)
    print('抓到 0x%X 区域 %d 字节' % (GLOBAL, len(blob)))
    if not blob:
        sys.exit(1)
    os.makedirs('blobs', exist_ok=True)
    open('blobs/gctx.bin', 'wb').write(blob)

    allf = []
    for mode in ('col4', 'tail', 'm12'):
        for o, t in frames(blob, mode, big=300.0):
            allf.append((o, t, mode))
    print('全部 cframe 候选: %d' % len(allf))

    # 步长分布
    offs = sorted(o for o, _, _ in allf)
    diffs = collections.Counter(b - a for a, b in zip(offs, offs[1:]) if 0 < b - a <= 0x200)
    print('最常见的相邻间距:', diffs.most_common(6))

    near = [(o, t, m) for o, t, m in allf if math.dist(t, CAM) < 800]
    print('\n离相机 800 单位内的变换: %d' % len(near))
    for o, t, m in sorted(near, key=lambda x: math.dist(x[1], CAM))[:20]:
        print('  +0x%05X %-5s t=(%9.1f,%9.1f,%9.1f) d=%.0f' % (o, m, t[0], t[1], t[2], math.dist(t, CAM)))
