#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""在 scanptr 命中的区域里找「实体指针数组 / cframe 变换数组」。"""
import os, sys, struct, math
sys.path.insert(0, r'C:\Users\MYX\Desktop\test-game\inject-kit')
from chase2 import multi, find_cframes, readable_ptr, f32, u64
from prop_pos_probe import rdm

CAM = (-7165.03, -221.49, 42.03)
TARGET = 0x1A0809CE0          # 我们的 P2020 道具实体

REGIONS = [
    (0x10DA0000, 0x20000, 'hits 0x10DB0E68/0x10DB22A8'),
    (0x12190000, 0x20000, 'hits 0x121976C0/0x12197BE0'),
    (0x124E0000, 0x20000, 'hits 0x124ED8E0'),
]


def ptr_runs(blob, base):
    """统计像实体指针的密度，返回 (密度最高窗口, 数量)"""
    hits = []
    for o in range(0, len(blob) - 8, 8):
        v = u64(blob, o)
        if 0x100000000 <= v < 0x00007FFFFFFF0000 and (v & 0xF) == 0:
            hits.append((o, v))
    return hits


if __name__ == '__main__':
    os.makedirs('blobs', exist_ok=True)
    for base, size, tag in REGIONS:
        print('\n=== 区域 0x%X (%s) ===' % (base, tag))
        blob = rdm(base, 0x10000)
        if not blob:
            print('  读取失败'); continue
        blob2 = rdm(base + 0x10000, 0x10000)
        if len(blob2 or b'') == 0x10000:
            blob = blob + blob2
        open('blobs/reg_%X.bin' % base, 'wb').write(blob)

        hits = ptr_runs(blob, base)
        print('  像堆指针的 qword: %d 个' % len(hits))
        idx = [o for o, v in hits if v == TARGET]
        if idx:
            print('  ★ 找到目标实体指针本身: %s' % [hex(base + o) for o in idx])

        cf = find_cframes(blob)
        print('  带世界平移的 cframe: %d 个' % len(cf))
        for o, t in cf[:10]:
            d = math.sqrt(sum((t[k] - CAM[k]) ** 2 for k in range(3)))
            print('    0x%X  t=(%9.2f,%9.2f,%9.2f)  离相机 %.0f' % (base + o, t[0], t[1], t[2], d))

        # 近相机的 float 三元组（半径 500）
        near = []
        for o in range(0, len(blob) - 12, 4):
            t = (f32(blob, o), f32(blob, o + 4), f32(blob, o + 8))
            if any(v != v or abs(v) > 60000 for v in t) or abs(t[0]) < 300:
                continue
            d = math.sqrt(sum((t[k] - CAM[k]) ** 2 for k in range(3)))
            if d < 500:
                near.append((d, base + o, t))
        near.sort()
        for d, a, t in near[:10]:
            print('    近点 0x%X d=%.1f (%9.2f,%9.2f,%9.2f)' % (a, d, *t))
