#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
register_kdtree.py -- 正式版平移配准（KD-tree，满足 codex 提的四条判据）

判据
  ① 不循环依赖：先枚举/抽样候选平移 T = V_i - M_j，再判内点
  ② 排除常量/重复：该偏移处三元组必须有 ≥2 个不同值，且参与实体 ≥3
  ③ 一对一：命中参照点不得被两个实体共享
  ④ 证据分级：只输出「本快照 / 0x1610 / 4B对齐 float32 / 单层」范围内的结论

输出
  artifacts/live-snapshot/analysis/registration.json
  artifacts/live-snapshot/analysis/live_vs_static.csv（仅当有候选时）

用法
  python tools/register_kdtree.py --snap artifacts/live-snapshot --tol 60
"""
import argparse, csv, json, math, os, struct, sys
import numpy as np
from scipy.spatial import cKDTree

OBJ = 0x1610


def load(snap):
    mani = json.load(open(os.path.join(snap, 'manifest.json'), encoding='utf-8'))
    ents, arr = [], []
    for r in mani['entities']:
        p = os.path.join(snap, r['file'])
        if not os.path.exists(p):
            continue
        b = open(p, 'rb').read()
        if len(b) < OBJ:
            continue
        ents.append(r)
        arr.append(np.frombuffer(b, dtype='<f4', count=OBJ // 4))
    F = np.stack(arr)
    mkj = json.load(open(os.path.join(snap, 'static', 'markers.json'), encoding='utf-8'))
    names, pts = [], []
    for m in mkj.get('point_markers', []):
        p = m.get('position')
        if p and len(p) == 3:
            names.append(m.get('marker', '?')); pts.append([float(v) for v in p])
    for r in mkj.get('regions', []) or []:
        for k in ('start', 'end'):
            v = r.get(k)
            if v and len(v) == 3:
                names.append('%s.%s' % (r.get('marker', '?'), k))
                pts.append([float(v) for v in v])
    M = np.array(pts, dtype=np.float64)
    return mani, ents, F, names, M


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--snap', default='artifacts/live-snapshot')
    ap.add_argument('--tol', type=float, default=60.0)
    ap.add_argument('--min-ents', type=int, default=3)
    ap.add_argument('--max-anchors', type=int, default=3)
    a = ap.parse_args()

    mani, ents, F, mnames, M = load(a.snap)
    tree = cKDTree(M)
    print('快照 %s  关卡 %s' % (mani['captured_at'], mani['level']))
    print('实体 %d  参照点 %d  参照点 std=(%.0f, %.0f, %.0f)'
          % (len(ents), len(M), *M.std(axis=0)))

    need = max(a.min_ents, 3)
    results = []
    n_off = OBJ // 4 - 3
    for off in range(n_off):
        V = F[:, off:off + 3].astype(np.float64)
        ok = np.isfinite(V).all(axis=1) & (np.abs(V) < 60000).all(axis=1)
        if ok.sum() < need:
            continue
        V = V[ok]
        if len(np.unique(np.round(V, 3), axis=0)) < 2:
            continue
        # 粗筛：至少 min-ents 个实体在某个轴上 >500（地图量级）
        # 注意：坐标字段可能只存在于少数类（例如只有 6 个 prop_survival），
        #       所以这里用绝对个数，不用占比，否则会漏掉真字段
        if int(((np.abs(V) > 500).any(axis=1)).sum()) < need:
            continue

        # 锚点：取 |值| 最大的几个实体，避免锚点本身无对应
        order = np.argsort(-np.abs(V).max(axis=1))[:a.max_anchors]
        cands = []
        for ai in order:
            cands.append(V[ai][None, :] - M)
        T = np.concatenate(cands, axis=0)          # nC × 3
        W = V[None, :, :] - T[:, None, :]          # nC × nE × 3
        d, idx = tree.query(W.reshape(-1, 3))
        d = d.reshape(T.shape[0], -1)
        idx = idx.reshape(T.shape[0], -1)
        inl = d <= a.tol
        cnt = inl.sum(axis=1)
        best = cnt.argmax()
        if cnt[best] < need:
            continue
        sel = idx[best][inl[best]]
        if len(np.unique(sel)) < cnt[best]:
            continue
        rms = float(np.sqrt((d[best][inl[best]] ** 2).mean()))
        if rms > a.tol * 0.5:
            continue
        results.append({
            'offset': hex(off * 4), 'inliers': int(cnt[best]), 'of': int(len(V)),
            'one_to_one': True, 'rms': round(rms, 3),
            'T': [round(float(x), 2) for x in T[best]],
            'markers': [mnames[i] for i in sel][:12],
        })

    results.sort(key=lambda r: (-r['inliers'], r['rms']))
    outdir = os.path.join(a.snap, 'analysis')
    os.makedirs(outdir, exist_ok=True)
    json.dump({'snapshot': mani['captured_at'], 'level': mani['level'],
               'entities': len(ents), 'markers': len(M),
               'tol': a.tol, 'candidates': results},
              open(os.path.join(outdir, 'registration.json'), 'w', encoding='utf-8'),
              ensure_ascii=False, indent=1)

    print('\n=== 通过全部判据的候选：%d 个 ===' % len(results))
    for r in results[:10]:
        print('  %s  内点 %d/%d  rms=%.2f  T=(%.1f, %.1f, %.1f)  标记:%s'
              % (r['offset'], r['inliers'], r['of'], r['rms'], r['T'][0], r['T'][1], r['T'][2],
                 ','.join(r['markers'][:3])))
    if not results:
        print('  无。结论：**证据不足**')
        print('  适用范围：本快照 / 0x%X 字节 / 4 字节对齐 float32 三元组 / 单层对象内' % OBJ)
        print('  未排除：父实体变换、间接指针链、非 float32 编码、0x%X 之外的数据' % OBJ)
    print('\n已写 %s' % os.path.join(outdir, 'registration.json'))
    return 0


if __name__ == '__main__':
    sys.exit(main())
