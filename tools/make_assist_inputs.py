#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
make_assist_inputs.py -- 给 nade-assist.ps1 生成输入文件（绕开驱动里失效的 findlocal/findteam）

驱动侧 findlocal / findteam 用的是旧构建 RVA，现构建（26772072）下返回 slots=0。
本脚本用新 RVA 直接枚举，写出脚本能解析的两个文件：

  C:\\ProgramData\\sc_findlocal.txt   至少一行含 idx= 且 inst=0x...
  C:\\ProgramData\\sc_findteam.txt    idx=N ... inst=0xXX ... hp=N ... pos=(x,y,z)

用法
  python tools/make_assist_inputs.py --mb 0x7FF794C60000 [--team 97] [--all-enemies]
"""
import argparse, json, os, re, struct, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
sys.path.insert(0, os.path.join(ROOT, 'inject-kit'))
from prop_pos_probe import rdm        # noqa: E402
from chase2 import multi              # noqa: E402

RVA_ENTITY_LIST = 0x6B53758
RVA_LOCAL = 0x3EAE768
RVA_LEVEL = 0x365A514
STRIDE = 0x20


def u64(b, i):
    return struct.unpack_from('<Q', b, i)[0]


def f32(b, i):
    return struct.unpack_from('<f', b, i)[0]


def u32(b, i):
    return struct.unpack_from('<I', b, i)[0]


def cstr(addr, n, cache):
    if addr in cache:
        return cache[addr]
    b = rdm(addr, n)
    s = b.split(b'\0')[0].decode('ascii', 'replace') if b else ''
    cache[addr] = s
    return s


def plausible(p):
    return (-20000 < p[0] < 20000 and -20000 < p[1] < 20000 and -3000 < p[2] < 5000
            and not (abs(p[0]) < 1 and abs(p[1]) < 1))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--mb', required=True)
    ap.add_argument('--team', type=int, default=97, help='优先按这个 team 过滤（训练场假人=97）')
    ap.add_argument('--all-enemies', action='store_true', help='不只 team 97，hp>0 的都收')
    a = ap.parse_args()
    mb = int(a.mb, 16)

    lvl = rdm(mb + RVA_LEVEL, 64)
    level = lvl.split(b'\0')[0].decode('ascii', 'replace') if lvl else '?'
    lp = rdm(mb + RVA_LOCAL, 8)
    local = u64(lp, 0) if lp else 0
    print('关卡 %s  本地实体 0x%X' % (level, local))
    if not local:
        print('本地实体读取失败'); return 1

    cam = rdm(local + 0x1F78, 24)
    camxyz = struct.unpack('<3f', cam[:12]) if cam else (0, 0, 0)
    print('相机 (%.1f, %.1f, %.1f)' % camxyz)

    head = rdm(mb + RVA_ENTITY_LIST, 0x200000)
    if not head:
        print('EntityList 读取失败'); return 1
    ents = []
    for i in range(0, len(head) - STRIDE, STRIDE):
        p = u64(head, i)
        if 0x10000 < p < 0x00007FFFFFFF0000 and (p & 7) == 0:
            ents.append((i // STRIDE, p))
    print('非空实体 %d' % len(ents))

    cache = {}
    rows = []
    for k in range(0, len(ents), 48):
        grp = ents[k:k + 48]
        segs = multi([(p, 0x480) for _, p in grp], tries=5)
        if not segs:
            continue
        for (idx, p), b in zip(grp, segs):
            if not b or len(b) < 0x480:
                continue
            team = u32(b, 0x340)
            hp = u32(b, 0x330)
            sigp = u64(b, 0x478)
            if not (0x10000 < sigp < 0x00007FFFFFFF0000):
                continue
            sig = cstr(sigp, 24, cache)
            if sig not in ('npc_dummie', 'player', 'prop_dynamic'):
                continue
            if hp <= 0 or hp > 200:
                continue
            if not a.all_enemies and sig == 'npc_dummie' and team != a.team:
                continue
            rows.append({'idx': idx, 'addr': p, 'sig': sig, 'team': team, 'hp': hp})
        if len(rows) >= 200:
            break

    # 取位置：假人 0x978，玩家 0x7830，取第一个像地图坐标的
    out = []
    for r in rows:
        pos = None
        for off in (0x978, 0x7830, 0x376C):
            b = rdm(r['addr'] + off, 12)
            if not b or len(b) != 12:
                continue
            p3 = (f32(b, 0), f32(b, 4), f32(b, 8))
            if plausible(p3):
                pos = p3
                break
        if pos is None:
            continue
        r['pos'] = pos
        out.append(r)
    print('可用的目标 %d 个' % len(out))

    local_txt = 'idx=%d inst=0x%X hp=100 team=%d pos=(%.2f,%.2f,%.2f)\n' % (
        out[0]['idx'] if out else 0, local, 0, *camxyz)
    open(r'C:\ProgramData\sc_findlocal.txt', 'w', encoding='utf-8').write(local_txt)

    lines = []
    for r in out:
        lines.append('idx=%d inst=0x%X hp=%d team=%d pos=(%.2f,%.2f,%.2f)'
                     % (r['idx'], r['addr'], r['hp'], r['team'], *r['pos']))
    open(r'C:\ProgramData\sc_findteam.txt', 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
    print('已写 sc_findlocal.txt / sc_findteam.txt')
    for l in lines[:6]:
        print('  ' + l)
    return 0


if __name__ == '__main__':
    sys.exit(main())
