#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""对比两份偏移表：refs/apex-offsets-latest.txt（旧） vs refs/apex-offsets-26772072.hpp（build 26772072）"""
import re, sys, json, collections

OLD = r'refs/apex-offsets-latest.txt'
NEW = r'refs/apex-offsets-26772072.hpp'

def parse_new(path):
    sec = None
    data = collections.OrderedDict()
    with open(path, encoding='utf-8', errors='replace') as f:
        for line in f:
            s = line.strip()
            m = re.match(r'^//\s*(\S+)\s*$', s)
            if m and not s.startswith('// Generated') and 'build' not in s.lower() and not s.startswith('// 20'):
                sec = m.group(1)
                data.setdefault(sec, {})
                continue
            m = re.match(r'constexpr auto (\w+)\s*=\s*(0x[0-9A-Fa-f]+)\s*;', s)
            if m and sec:
                data[sec][m.group(1)] = int(m.group(2), 16)
    return data

def parse_old(path):
    sec = None
    data = collections.OrderedDict()
    with open(path, encoding='utf-8', errors='replace') as f:
        for line in f:
            s = line.strip()
            m = re.match(r'^\[(\S+)\]', s)
            if m:
                sec = m.group(1)
                data.setdefault(sec, {})
                continue
            m = re.match(r'^(\w+)\s*=\s*(0x[0-9A-Fa-f]+)', s)
            if m and sec:
                data[sec][m.group(1)] = int(m.group(2), 16)
    return data

if __name__ == '__main__':
    old = parse_old(OLD)
    new = parse_new(NEW)
    print('旧表: %d 段 / %d 项' % (len(old), sum(len(v) for v in old.values())))
    print('新表: %d 段 / %d 项' % (len(new), sum(len(v) for v in new.values())))

    print('\n=== [Mics] 变化 ===')
    for k, v in new.get('Mics', {}).items():
        o = old.get('Mics', {}).get(k)
        if o is None:
            print('  + %-28s 0x%X  (新增)' % (k, v))
        elif o != v:
            print('  ~ %-28s 0x%X -> 0x%X  (Δ%+d)' % (k, o, v, v - o))

    print('\n=== 新增/删除的段 ===')
    for s in new:
        if s not in old:
            print('  + [%s] (%d 项)' % (s, len(new[s])))
    for s in old:
        if s not in new:
            print('  - [%s] (%d 项)' % (s, len(old[s])))

    print('\n=== 段内字段变化（只列 offset 变化的） ===')
    for s in new:
        if s not in old or s == 'Mics':
            continue
        o, n = old[s], new[s]
        changed = [(k, o[k], n[k]) for k in n if k in o and o[k] != n[k]]
        added = [k for k in n if k not in o]
        if changed or added:
            print('  [%s]  改动 %d 项, 新增 %d 项' % (s, len(changed), len(added)))
            for k, a, b in changed[:12]:
                print('     ~ %-34s 0x%X -> 0x%X (Δ%+d)' % (k, a, b, b - a))
            if added:
                print('     + %s' % ', '.join(added[:14]))
