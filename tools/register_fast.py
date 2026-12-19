#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
register_fast.py -- 向量化平移配准（修正版）

相对上一版的改动
  · numpy 向量化：每个偏移一次性算「所有实体 × 所有标记」的距离矩阵
  · 先剪枝：只保留三元组像地图坐标的偏移（|x| 或 |y| 在 1000..20000）
  · 恒等/重复字段排除、内点率 ≥0.7、命中标记必须一对一、残差 RMS ≤ tol/2

用法
  python tools/register_fast.py --snap artifacts/live-snapshot --tol 60
"""
import argparse, json, math, os, struct, sys
import numpy as np

OBJ = 0x1610


def load_markers(path):
    d = json.load(open(path, encoding='utf-8'))
    pts = []
    for m in d.get('point_markers', []):
        p = m.get('position')
        if p and len(p) == 3:
            pts.append((m.get('marker', '?'), [float(v) for v in p]))
    for r in d.get('regions', []) or []:
        for k in ('start', 'end'):
            v = r.get(k)
            if v and len(v) == 3:
                pts.append((r.get('marker', '?') + '.' + k, [float(x) for x in v]))
    return d, pts


def load_entities(snap):
    mani = json.load(open(os.path.join(snap, 'manifest.json'), encoding='utf-8'))
    ents = []
    for r in mani['entities']:
        p = os.path.join(snap, r['file'])
        if not os.path.exists(p):
            continue
        blob = open(p, 'rb').read()
        if len(blob) >= OBJ:
            ents.append({'meta': r, 'blob': blob})
    return mani, ents


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--snap', default='artifacts/live-snapshot')
    ap.add_argument('--tol', type=float, default=60.0)
    ap.add_argument('--min-ents', type=int, default=3)
    a = ap.parse_args()

    mani, ents = load_entities(a.snap)
    meta, mk = load_markers(os.path.join(a.snap, 'static', 'markers.json'))
    M = np.array([p for _, p in mk], dtype=np.float64)
    print('快照 %s  关卡 %s  实体 %d  参照点 %d' % (mani['captured_at'], mani['level'], len(ents), len(M)))

    # 预取所有实体对象为 float32 视图
    F = np.stack([np.frombuffer(e['blob'], dtype='<f4', count=OBJ // 4) for e in ents])
    nE = F.shape[0]

    results = []
    for off in range(0, OBJ // 4 - 3):
        V = F[:, off:off + 3].astype(np.float64)          # nE × 3
        ok = np.isfinite(V).all(axis=1) & (np.abs(V) < 60000).all(axis=1)
        if ok.sum() < a.min_ents:
            continue
        V = V[ok]
        if not ((np.abs(V[:, 0]) > 1000).any() or (np.abs(V[:, 1]) > 1000).any()):
            continue
        # 重复/常量排除
        if len(np.unique(np.round(V, 2), axis=0)) < 2:
            continue

        # 距离矩阵：nE × nM
        D = np.linalg.norm(V[:, None, :] - M[None, :, :], axis=2)
        near = D.argmin(axis=1)
        nd = D.min(axis=1)

        # 候选平移：由每个实体点与每个标记配对得到
        T = (V[:, None, :] - M[None, :, :]).reshape(-1, 3)
        if len(T) > 4000:                                  # 抽样上限，保证速度
            idx = np.linspace(0, len(T) - 1, 4000).astype(int)
            T = T[idx]

        # 对每个候选 T 打分（向量化）
        W = V[None, :, :] - T[:, None, :]                  # nT × nE × 3
        D2 = np.linalg.norm(W[:, :, None, :] - M[None, None, :, :], axis=3)  # nT × nE × nM
        mind = D2.min(axis=2)                              # nT × nE
        argm = D2.argmin(axis=2)
        inlier = mind <= a.tol
        cnt = inlier.sum(axis=1)
        need = max(a.min_ents, int(0.7 * len(V)))
        good = np.where(cnt >= need)[0]
        for t in good:
            sel = argm[t][inlier[t]]
            uniq = len(np.unique(sel))
            if uniq < cnt[t]:
                continue
            rms = float(np.sqrt((mind[t][inlier[t]] ** 2).mean()))
            if rms > a.tol * 0.5:
                continue
            results.append((int(cnt[t]), uniq, rms, off * 4, tuple(np.round(T[t], 2)), len(V)))

    results.sort(key=lambda x: (-x[0], x[2]))
    print('\n=== 候选（内点优先，前 12）===')
    if not results:
        print('  无满足全部判据的偏移 → 结论：**证据不足**')
        print('  适用范围：本快照 / 0x%X 字节 / 4 字节对齐 float32 / 单层对象内' % OBJ)
    for c, u, r, off, T, n in results[:12]:
        print('  +0x%04X  内点 %d/%d  唯一 %d  rms=%.2f  T=(%.2f, %.2f, %.2f)'
              % (off, c, n, u, r, T[0], T[1], T[2]))
    return 0


if __name__ == '__main__':
    sys.exit(main())
