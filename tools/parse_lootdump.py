#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
parse_lootdump.py -- 解析 R5Flowstate mod 导出的实体快照（script_warning.log 里的 [LOOTDUMP] 行）

行格式：[LOOTDUMP] <entindex>|<scriptName>|<model>|<x>|<y>|<z>

用法
  python tools/parse_lootdump.py <script_warning.log> [--json out.json]
"""
import argparse, json, re, sys, collections, os

LINE = re.compile(r'\[LOOTDUMP\] (\d+)\|([^|]*)\|([^|]*)\|(-?[\d.eE+]+)\|(-?[\d.eE+]+)\|(-?[\d.eE+]+)')

WEAPON_HINTS = ('/weapons/', 'w_loot_wep', 'weapon_', 'mshop/weapons')
LOOT_HINTS = ('loot', 'health_pickup', 'armor_pickup', 'backpack', 'shield_')


def parse(path):
    ents = {}
    with open(path, encoding='utf-8', errors='replace') as f:
        for line in f:
            m = LINE.search(line)
            if not m:
                continue
            idx = int(m.group(1))
            ents[idx] = {
                'idx': idx,
                'script': m.group(2),
                'model': m.group(3),
                'pos': (float(m.group(4)), float(m.group(5)), float(m.group(6))),
            }
    return ents


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('log')
    ap.add_argument('--json', default=None)
    a = ap.parse_args()

    ents = parse(a.log)
    print('实体条目 %d 个' % len(ents))

    scripts = collections.Counter(e['script'] for e in ents.values() if e['script'])
    print('\n非空 scriptName %d 种:' % len(scripts))
    for s, c in scripts.most_common(20):
        print('  %-28s %d' % (s, c))

    models = collections.Counter(e['model'] for e in ents.values() if e['model'])
    print('\n不同 model %d 种，前 10:' % len(models))
    for s, c in models.most_common(10):
        print('  %-70s %d' % (s[:70], c))

    weapons = [e for e in ents.values()
               if any(h in e['model'].lower() for h in WEAPON_HINTS)]
    lootish = [e for e in ents.values()
               if any(h in e['model'].lower() for h in LOOT_HINTS)]
    print('\n武器模型 %d 个，物资类模型 %d 个' % (len(weapons), len(lootish)))

    # 按 scriptName 聚合（训练场的刷点标记都在这里：cloot4_* / ammo_*）
    by_script = collections.defaultdict(list)
    for e in ents.values():
        if e['script']:
            by_script[e['script']].append(e['pos'])
    print('\n=== 按 scriptName 聚合的刷点标记 ===')
    for s in sorted(by_script, key=lambda k: -len(by_script[k])):
        pts = by_script[s]
        head = ' '.join('(%.1f,%.1f,%.1f)' % p for p in pts[:3])
        print('  %-30s x%-3d  %s%s' % (s, len(pts), head, ' ...' if len(pts) > 3 else ''))

    # 按模型聚合成刷点表
    table = collections.defaultdict(list)
    for e in weapons + lootish:
        table[e['model']].append(tuple(round(v, 2) for v in e['pos']))

    print('\n=== 武器/物资刷点表（按模型聚合）===')
    for mdl in sorted(table, key=lambda k: -len(table[k])):
        pts = table[mdl]
        print('  %-64s x%-3d  首点=(%.1f, %.1f, %.1f)'
              % (mdl[:64], len(pts), pts[0][0], pts[0][1], pts[0][2]))

    if a.json:
        out = {
            'by_model': {mdl: pts for mdl, pts in table.items()},
            'by_script': {s: pts for s, pts in by_script.items()},
        }
        with open(a.json, 'w', encoding='utf-8') as f:
            json.dump(out, f, ensure_ascii=False, indent=1)
        print('\n已写 %s（模型 %d 个，标记 %d 个）' % (a.json, len(out['by_model']), len(out['by_script'])))
    return 0


if __name__ == '__main__':
    sys.exit(main())
