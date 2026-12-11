#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
register_translation.py -- 在离线实体快照里做「平移配准」，找坐标字段（修正版算法）

针对上一版方法的四个缺陷做的修正：

  ① 不假设「最近标记」是对的 → 用 RANSAC 直接枚举候选平移 T = v(entity,off) - m(marker)
  ② 不做循环依赖 → 先估 T 再判内点，量化指标是「内点数 + 唯一匹配数 + 残差」
  ③ 排除常量/重复字段 → 同一偏移处所有实体的三元组必须有 ≥2 个不同值；
     且要求命中的标记**互不相同**（一对一）
  ④ 未命中只记为「证据不足」→ 输出的结论带明确适用范围

判据（全部满足才算命中）
  · 参与实体 ≥ 3 且三元组值互不相同
  · 内点率 ≥ 0.7
  · 命中的静态标记互不相同（一对一）
  · 残差 RMS ≤ tol

用法
  python tools/register_translation.py --snap artifacts/live-snapshot --tol 60
"""
import argparse, json, math, os, struct, sys
from itertools import combinations

OBJ = 0x1610
CANDIDATE_SIGS = {'prop_survival', 'prop_arsenal', 'prop_dynamic', 'prop_loot_grabber',
                  'info_target', 'viewmodel', 'sky_camera', 'ziprail', 'worldspawn',
                  'player_waypoint', 'player', 'prop_door'}


def f32(b, i):
    return struct.unpack_from('<f', b, i)[0]


def load_markers(path):
    d = json.load(open(path, encoding='utf-8'))
    out = []
    for m in d.get('point_markers', []):
        p = m.get('position')
        if p and len(p) == 3:
            out.append((m.get('marker', '?'), tuple(float(v) for v in p)))
    for r in d.get('regions', []) or []:
        for k in ('start', 'end'):
            v = r.get(k)
            if v and len(v) == 3:
                out.append((r.get('marker', '?') + '.' + k, tuple(float(x) for x in v)))
    return d, out


def load_entities(snap):
    mani = json.load(open(os.path.join(snap, 'manifest.json'), encoding='utf-8'))
    ents = []
    for r in mani['entities']:
        if r['signifier'] and r['signifier'] not in CANDIDATE_SIGS:
            continue
        p = os.path.join(snap, r['file'])
        if not os.path.exists(p):
            continue
        blob = open(p, 'rb').read()
        if len(blob) < OBJ:
            continue
        ents.append({'meta': r, 'blob': blob})
    return mani, ents


def triples_at(blob, off):
    t = (f32(blob, off), f32(blob, off + 4), f32(blob, off + 8))
    for v in t:
        if v != v or abs(v) > 60000.0:
            return None
    return t


def evaluate(pts, markers, T, tol):
    """给定平移 T，返回 (内点数, 唯一标记数, rms, 残差列表)"""
    used = set()
    resid = []
    inl = 0
    for name, p in pts:
        w = (p[0] - T[0], p[1] - T[1], p[2] - T[2])
        best = None
        for mi, (mn, mp) in enumerate(markers):
            d = math.dist(w, mp)
            if best is None or d < best[0]:
                best = (d, mi)
        if best and best[0] <= tol:
            inl += 1
            used.add(best[1])
            resid.append(best[0])
    rms = math.sqrt(sum(r * r for r in resid) / len(resid)) if resid else 1e9
    return inl, len(used), rms, resid


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--snap', default='artifacts/live-snapshot')
    ap.add_argument('--tol', type=float, default=60.0)
    ap.add_argument('--min-ents', type=int, default=3)
    ap.add_argument('--off-rel-max', type=int, default=OBJ - 12)
    a = ap.parse_args()

    mani, ents = load_entities(a.snap)
    print('快照 %s  关卡 %s  参与实体 %d 个' % (mani['captured_at'], mani['level'], len(ents)))
    mj = os.path.join(a.snap, 'static', 'markers.json')
    meta, markers = load_markers(mj)
    print('静态参照点 %d 个' % len(markers))

    best_overall = []
    for off in range(0, a.off_rel_max, 4):
        pts = []
        for e in ents:
            t = triples_at(e['blob'], off)
            if t is None:
                continue
            if abs(t[0]) < 100.0 and abs(t[1]) < 100.0:
                continue
            pts.append((e['meta']['signifier'] + '#' + e['meta']['addr'], t))
        if len(pts) < a.min_ents:
            continue
        # ③ 常量/重复字段排除
        uniq = {tuple(round(v, 3) for v in t) for _, t in pts}
        if len(uniq) < 2:
            continue

        cands = set()
        for _, p in pts:
            for _, m in markers:
                cands.add((round(p[0] - m[0], 2), round(p[1] - m[1], 2), round(p[2] - m[2], 2)))
        for T in cands:
            inl, uniqm, rms, _ = evaluate(pts, markers, T, a.tol)
            if inl < max(a.min_ents, int(0.7 * len(pts))):
                continue
            if uniqm < inl:          # 必须一对一
                continue
            if rms > a.tol * 0.5:
                continue
            best_overall.append((inl, uniqm, rms, off, T, len(pts)))

    best_overall.sort(key=lambda x: (-x[0], x[2]))
    print('\n=== 候选（按内点数排序，前 10）===')
    if not best_overall:
        print('  无满足全部判据的偏移 → 结论：**证据不足**（不是"不存在"）')
        print('  适用范围：本快照 / 0x%X 字节 / 4 字节对齐 float32 三元组 / 单层对象内' % OBJ)
        return 0

    for inl, uniqm, rms, off, T, n in best_overall[:10]:
        print('  偏移 +0x%04X  内点 %d/%d  唯一标记 %d  rms=%.2f  平移 T=(%.2f, %.2f, %.2f)'
              % (off, inl, n, uniqm, rms, T[0], T[1], T[2]))

    inl, uniqm, rms, off, T, n = best_overall[0]
    print('\n=== 详细验证（最佳偏移 +0x%04X，T=(%.2f, %.2f, %.2f)）===' % (off, T[0], T[1], T[2]))
    pts = []
    for e in ents:
        t = triples_at(e['blob'], off)
        if t is None:
            continue
        if abs(t[0]) < 100.0 and abs(t[1]) < 100.0:
            continue
        pts.append((e['meta']['signifier'], e['meta']['addr'], t))
    rows = []
    for sig, addr, p in pts:
        w = (p[0] - T[0], p[1] - T[1], p[2] - T[2])
        bd, bn = min(((math.dist(w, mp), mn) for mn, mp in markers), key=lambda x: x[0])
        rows.append((addr, sig, w, bn, bd))
        print('  %-18s %-16s (%.1f, %.1f, %.1f)  ≈ %-24s d=%.1f'
              % (addr, sig, w[0], w[1], w[2], bn, bd))
    print('\n注意：以上仍属「候选」，需在**第二份快照**（换位置/换实例）复现同一偏移与同一 T 才能定论。')
    return 0


if __name__ == '__main__':
    sys.exit(main())
