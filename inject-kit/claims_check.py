#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""测试驱动的 rdm 多段读取语法，并直接用一次调用核对 UC 帖子里的三个偏移。"""
import sys, struct
sys.path.insert(0, r'C:\Users\MYX\Desktop\test-game\inject-kit')
from prop_pos_probe import send, read_rd, _mtime, RD
import time, os

PROP_A = 0x1A0809CE0
PROP_B = 0x1A080B2F0


def multi(pairs, tries=8):
    """pairs = [(addr, len), ...]"""
    cmd = 'rdm %d ' % len(pairs) + ' '.join('0x%X %d' % (a, l) for a, l in pairs)
    for _ in range(tries):
        t0 = _mtime(RD)
        if not send(cmd):
            time.sleep(0.2)
            continue
        for _ in range(40):
            time.sleep(0.06)
            if _mtime(RD) == t0:
                continue
            segs = read_rd()
            if segs and len(segs) == len(pairs) and all(len(s) == l for s, (a, l) in zip(segs, pairs)):
                return segs
        time.sleep(0.2)
    return None


def u32(b, i):
    return struct.unpack_from('<I', b, i)[0]


def f32(b, i):
    return struct.unpack_from('<f', b, i)[0]


def q(b, i):
    return struct.unpack_from('<Q', b, i)[0]


def cstr(addr, n=48):
    segs = multi([(addr, n)])
    if not segs:
        return None
    b = segs[0]
    return b.split(b'\0')[0].decode('ascii', 'replace')


if __name__ == '__main__':
    pairs = [(PROP_A, 0x20), (PROP_B, 0x20)]
    segs = multi(pairs)
    print('多段语法测试：', 'OK' if segs else 'FAIL')
    if segs:
        for s in segs:
            print('  ', ' '.join('%02X' % c for c in s[:8]))

    print('\n=== 单个道具实体按 UC 帖子逐项核对（0x%X） ===' % PROP_A)
    # 一次抓 0x0~0x480 与 0x15C0~0x16B0 两段
    segs = multi([(PROP_A, 0x480), (PROP_A + 0x15C0, 0xF0)])
    if not segs:
        print('读取失败')
        sys.exit(1)
    head, tail = segs

    print('  +0x170 m_vecAbsOrigin  = (%9.3f, %9.3f, %9.3f)' % (f32(head, 0x170), f32(head, 0x174), f32(head, 0x178)))
    print('  +0x178 m_localOrigin   = (%9.3f, %9.3f, %9.3f)' % (f32(head, 0x178), f32(head, 0x17C), f32(head, 0x180)))
    print('  +0x17C UC 的 origin    = %9.3f  (u32=0x%08X)' % (f32(head, 0x17C), u32(head, 0x17C)))
    print('  +0x180 m_angAbsRotation= (%9.3f, %9.3f, %9.3f)' % (f32(head, 0x180), f32(head, 0x184), f32(head, 0x188)))
    mnp = q(head, 0x30)
    print('  +0x30  m_ModelName ptr = 0x%X -> %s' % (mnp, cstr(mnp) if mnp > 0x10000 else 'invalid'))
    print('  +0x478 sig ptr         = 0x%X -> %s' % (q(head, 0x478), cstr(q(head, 0x478)) if q(head, 0x478) > 0x10000 else 'invalid'))

    print('\n  --- 0x15C0~0x16B0 区段（表里 PropSurvival/WeaponX 字段） ---')
    for off in (0x15D0, 0x15D4, 0x15D8, 0x15E0, 0x15F0, 0x15F4, 0x15F8, 0x160C, 0x1610, 0x1616, 0x161C, 0x1654, 0x1655, 0x1656, 0x16A4):
        p = off - 0x15C0
        if p + 4 <= len(tail):
            print('    +0x%04X  u32=0x%08X  f32=%12.3f' % (off, u32(tail, p), f32(tail, p)))
