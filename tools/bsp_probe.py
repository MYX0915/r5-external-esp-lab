#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
bsp_probe.py -- 直接从 VPK 数据文件里找 BSP（跳过目录索引的格式差异）

思路：VPK 里的条目默认不压缩，所以直接在 pak000_000.vpk 里搜 'VBSP' 魔数，
      读到头部后按 Respawn/Source 的 lump 表解析，导出 LUMP_ENTITIES（通常是 0 号）。

用法
  python tools/bsp_probe.py <pak000_000.vpk> [--dump-entities out.txt]
"""
import argparse, os, struct, sys

MAGIC = b'VBSP'


def find_bsp(data):
    hits, off = [], 0
    while True:
        i = data.find(MAGIC, off)
        if i < 0:
            break
        hits.append(i)
        off = i + 4
    return hits


def parse_header(data, base):
    """返回 (version, lumps[(idx, off, len)], header_size_guess)"""
    ver = struct.unpack_from('<i', data, base + 4)[0]
    p = base + 8
    lumps = []
    # Source: 64 lumps; Respawn (Titanfall/Apex): 128 lumps
    for i in range(128):
        if p + 8 > len(data):
            break
        off, ln = struct.unpack_from('<II', data, p)
        lumps.append((i, off, ln))
        p += 8
        # 合理性：lump 0 的 offset 通常是头部大小（约 0x420~0x800），长度 > 0
        if i >= 64 and off == 0 and ln == 0 and i > 100:
            break
    return ver, lumps


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('pak')
    ap.add_argument('--dump-entities', default=None)
    a = ap.parse_args()

    data = open(a.pak, 'rb').read()
    print('数据文件 %s  %.1f MB' % (a.pak, len(data) / 1e6))
    hits = find_bsp(data)
    print('VBSP 魔数命中 %d 处: %s' % (len(hits), [hex(h) for h in hits[:8]]))

    for base in hits[:4]:
        ver, lumps = parse_header(data, base)
        nz = [l for l in lumps if l[2] > 0]
        print('\n--- BSP @0x%X  version=%d  lump 非空 %d 个 ---' % (base, ver, len(nz)))
        # lump0 若是实体，偏移应落在 header 之后
        sane = [l for l in nz if 0 < l[1] < len(data) - base]
        print('  前 8 个非空 lump: %s' % [(i, hex(o), ln) for i, o, ln in nz[:8]])
        if not sane:
            print('  lump 表不合理，跳过')
            continue
        # 取 0 号 lump 当前 1024 字节看一眼
        i0, o0, l0 = nz[0]
        start = base + o0
        head = data[start:start + 200]
        print('  lump[%d] off=0x%X len=%d  头 80 字节: %r' % (i0, o0, l0, head[:80]))
        # 是否像 entity lump（一堆 key-value 文本）
        is_text = sum(1 for c in head if 9 <= c <= 13 or 32 <= c < 127) > len(head) * 0.85
        print('  像文本实体块: %s' % is_text)

        if a.dump_entities:
            ent = data[start:start + l0]
            with open(a.dump_entities, 'wb') as f:
                f.write(ent)
            print('  已导出 lump[%d] %d 字节 -> %s' % (i0, l0, a.dump_entities))
            s = ent.decode('latin-1')
            for kw in ('prop_arsenal', 'prop_survival', 'prop_dynamic', 'info_target',
                       'weaponx', 'npc_dummie'):
                print('    %-14s %d 次' % (kw, s.count(kw)))
            idx = s.find('prop_arsenal')
            if idx >= 0:
                print('    --- prop_arsenal 首个实体上下文 ---')
                print(s[max(0, idx - 300):idx + 400])
        break
    return 0


if __name__ == '__main__':
    sys.exit(main())
