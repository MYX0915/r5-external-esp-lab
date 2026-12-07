#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
entity_pool_scan.py -- 用一次大块 rdm 走实体池，按 m_iSignifierName(+0x478) 给实体分类

已知：prop_survival 实体在池中按 0x1610 步长连续排列，
      m_iSignifierName(0x478) 是指向类名字符串的指针（本构建实测有效）。
"""
import os, struct, sys, time
from prop_pos_probe import rdm

BASE = 0x1A0809CE0
STRIDE = 0x1610
N = 24

def f32(b, i):
    return struct.unpack_from('<f', b, i)[0]

def u32(b, i):
    return struct.unpack_from('<I', b, i)[0]

def u64(b, i):
    return struct.unpack_from('<Q', b, i)[0]

def read_cstr(addr, maxlen=40):
    b = rdm(addr, 32)
    if not b:
        return None
    end = b.find(b'\0')
    if end < 0:
        end = len(b)
    try:
        return b[:end].decode('ascii')
    except UnicodeDecodeError:
        return None

if __name__ == '__main__':
    size = STRIDE * N
    blob = rdm(BASE, size)
    if not blob:
        print('读取失败')
        sys.exit(1)
    os.makedirs('blobs', exist_ok=True)
    with open('blobs/pool_%X.bin' % BASE, 'wb') as f:
        f.write(blob)
    print('pool dump %d bytes ok' % len(blob))

    seen = {}
    for k in range(N):
        p = k * STRIDE
        if p + 0x480 > len(blob):
            break
        ent = BASE + p
        vt = u64(blob, p)
        sigp = u64(blob, p + 0x478)
        namep = blob[p + 0x481: p + 0x481 + 20]
        nm = namep.split(b'\0')[0].decode('ascii', 'replace')
        inmod = (vt >> 40) == 0x7FF6 or (0x7FF600000000 <= vt < 0x7FFF00000000)
        print('0x%X vt=0x%X%s sig=0x%X name=%r' % (ent, vt, '' if inmod else ' (vt?)', sigp, nm))
        if sigp:
            seen.setdefault(sigp, []).append(ent)

    print('\n=== 去重后的 signifier 指针 ===')
    for sigp, ents in seen.items():
        s = read_cstr(sigp)
        print('  0x%X  x%-3d %s' % (sigp, len(ents), s))
