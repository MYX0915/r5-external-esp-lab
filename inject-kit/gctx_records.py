#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""解析全局上下文里的实例记录（步长 0xB0），看记录里是否有 entity 指针 / 句柄，以及平移分布。"""
import os, sys, struct, math, collections
sys.path.insert(0, r'C:\Users\MYX\Desktop\test-game\inject-kit')
from chase2 import f32, u64, readable_ptr
from find_frame2 import frames

BLOB = 'blobs/gctx.bin'
BASE = 0x439EFE80
CAM = (-7164.14, -220.48, 42.03)
PROP = 0x1A0809CE0


def u32(b, i):
    return struct.unpack_from('<I', b, i)[0]


if __name__ == '__main__':
    b = open(BLOB, 'rb').read()
    fr = frames(b, 'col4', big=300.0)
    offs = [o for o, t in fr]
    print('col4 帧 %d 个；前 10 个偏移: %s' % (len(offs), [hex(o) for o in offs[:10]]))

    # 用 0xB0 步长把帧串成记录
    stride = 0xB0
    groups = collections.defaultdict(list)
    for o, t in fr:
        groups[o % stride].append(o)
    best = max(groups.items(), key=lambda kv: len(kv[1]))
    r0 = min(best[1])
    print('最佳记录相位余数=0x%X，起始 0x%X，共 %d 条' % (best[0], r0, len(best[1])))

    print('\n=== 记录样本（每 0xB0 一条）===')
    for k in range(min(12, len(best[1]))):
        o = r0 + k * stride
        t = [f32(b, o + 4 * j) for j in range(3)]
        # 记录里的 qword 是否有实体/堆指针
        ptrs = []
        for p in range(o, min(o + stride, len(b) - 8), 8):
            v = u64(b, p)
            if readable_ptr(v):
                ptrs.append((p - o, v))
        print('  rec[%2d] @0x%X  t=(%9.1f,%9.1f,%9.1f) d=%.0f  指针=%s'
              % (k, BASE + o, t[0], t[1], t[2], math.dist(t, CAM),
                 [(hex(a), hex(v)) for a, v in ptrs][:4]))

    print('\n=== 全部 0xB0 记录里出现过的实体指针 ===')
    ents = collections.Counter()
    for o in range(0, len(b) - 8, 8):
        v = u64(b, o)
        if 0x1A0000000 <= v < 0x1B0000000 and (v & 0xF) == 0:
            ents[v] += 1
    print('  实体区间指针 %d 个，去重 %d 个' % (sum(ents.values()), len(ents)))
    print('  我们的道具 0x%X 出现 %d 次' % (PROP, ents.get(PROP, 0)))

    print('\n=== 平移分布（前 20 条不重复）===')
    seen = []
    for o, t in fr:
        if all(math.dist(t, s) > 5 for s in seen):
            seen.append(t)
        if len(seen) >= 20:
            break
    for t in seen:
        print('   (%9.1f,%9.1f,%9.1f)  d=%.0f' % (t[0], t[1], t[2], math.dist(t, CAM)))
