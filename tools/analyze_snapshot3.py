#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
analyze_snapshot3.py -- 全量快照（239 个 prop_survival）上的配准 + 阳性对照

流程
  1. 预筛偏移：三元组的离散度必须和静态点云同量级（各轴比 0.2~5），且中位 |x| > 500
  2. 对预筛后的偏移做 KD-tree 平移配准（锚点 × 全部参照点枚举 T，再判内点）
  3. 阳性对照：向 20 个 prop_survival 注入已知坐标，验证同一条流水线能检出
"""
import argparse, json, os, sys
import numpy as np
from scipy.spatial import cKDTree

OBJ = 0x1610
SIGS = ('prop_survival', 'prop_arsenal', 'weaponx', 'prop_dynamic')


def load(snap):
    mani = json.load(open(os.path.join(snap, 'manifest.json'), encoding='utf-8'))
    ents, arr = [], []
    for r in mani['entities']:
        if r['signifier'] not in SIGS:
            continue
        p = os.path.join(snap, r['file'])
        if not os.path.exists(p):
            continue
        b = open(p, 'rb').read()
        if len(b) < OBJ:
            continue
        ents.append(r)
        arr.append(np.frombuffer(b, dtype='<f4', count=OBJ // 4).astype(np.float64))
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
    return mani, ents, np.stack(arr), names, np.array(pts, dtype=np.float64)


def prefilter(F, mstd):
    out = []
    for ow in range(OBJ // 4 - 3):
        V = F[:, ow:ow + 3]
        ok = np.isfinite(V).all(axis=1) & (np.abs(V) < 60000).all(axis=1)
        if ok.sum() < 20:
            continue
        V = V[ok]
        if len(np.unique(np.round(V, 2), axis=0)) < 20:
            continue
        if np.median(np.abs(V[:, 0])) < 500 and np.median(np.abs(V[:, 1])) < 500:
            continue
        s = V.std(axis=0) + 1e-9
        ratio = s / mstd
        if not (0.2 <= min(ratio) and max(ratio) <= 5.0):
            continue
        out.append(ow)
    return out


def register(F, curs, M, tree, tol, need, shuffle=None):
    res = []
    for ow in curs:
        V = F[:, ow:ow + 3]
        ok = np.isfinite(V).all(axis=1) & (np.abs(V) < 60000).all(axis=1)
        V = V[ok]
        if len(V) < need:
            continue
        if shuffle is not None:
            V = V[shuffle.permutation(len(V))]
        ai = int(np.argmax(np.abs(V).max(axis=1)))
        T = V[ai][None, :] - M
        W = V[None, :, :] - T[:, None, :]
        d, idx = tree.query(W.reshape(-1, 3))
        d = d.reshape(T.shape[0], -1); idx = idx.reshape(T.shape[0], -1)
        inl = d <= tol
        cnt = inl.sum(axis=1); b = int(cnt.argmax())
        if cnt[b] < need:
            continue
        sel = idx[b][inl[b]]
        if len(np.unique(sel)) < cnt[b]:
            continue
        rms = float(np.sqrt((d[b][inl[b]] ** 2).mean()))
        if rms > tol * 0.5:
            continue
        res.append((int(cnt[b]), ow * 4, tuple(np.round(T[b], 2)), round(rms, 2), len(V)))
    res.sort(key=lambda x: -x[0])
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--snap', default='artifacts/live-snapshot-3')
    ap.add_argument('--tol', type=float, default=60.0)
    ap.add_argument('--need', type=int, default=20)
    a = ap.parse_args()

    mani, ents, F, mnames, M = load(a.snap)
    tree = cKDTree(M)
    print('快照 %s  关卡 %s' % (mani['captured_at'], mani['level']))
    print('参与实体 %d（prop_survival/prop_arsenal/weaponx/prop_dynamic）  参照点 %d' % (len(ents), len(M)))
    print('参照点 std = (%.0f, %.0f, %.0f)' % tuple(M.std(axis=0)))

    curs = prefilter(F, M.std(axis=0))
    print('\n预筛后候选偏移 %d 个: %s' % (len(curs), [hex(o * 4) for o in curs[:20]]))

    print('\n① 阳性对照（向 20 个 prop_survival 注入 0xA00 处坐标）')
    F2 = F.copy()
    ps = [i for i, e in enumerate(ents) if e['signifier'] == 'prop_survival'][:20]
    T_true = np.array([-2300.0, 480.0, 1595.0])
    for j, i in enumerate(ps):
        F2[i, 0xA00 // 4:0xA00 // 4 + 3] = M[(j * 7) % len(M)] + T_true
    if 0xA00 // 4 not in curs:
        curs2 = sorted(set(curs) | {0xA00 // 4})
    else:
        curs2 = curs
    r = register(F2, curs2, M, tree, a.tol, min(a.need, len(ps)))
    for c in r[:3]:
        print('   → 偏移 0x%X 内点 %d/%d T=%s rms=%.2f' % (c[1], c[0], c[4], c[2], c[3]))
    print('   %s' % ('✅ 检出注入偏移' if any(c[1] == 0xA00 for c in r) else '❌ 漏检'))

    print('\n② 随机基线（20 次打乱）')
    rng = np.random.default_rng(7)
    hits = 0
    for _ in range(20):
        rr = register(F, curs2, M, tree, a.tol, a.need, shuffle=rng)
        if rr:
            hits += 1
    print('   出现候选 %d/20' % hits)

    print('\n③ 真数据')
    r = register(F, curs2, M, tree, a.tol, a.need)
    if not r:
        print('   通过判据的候选：0 个 → **证据不足**（本快照 / 0x%X / 4B float32 / 单层）' % OBJ)
    else:
        for c in r[:8]:
            print('   候选 偏移 0x%X 内点 %d/%d T=%s rms=%.2f' % (c[1], c[0], c[4], c[2], c[3]))
    return 0


if __name__ == '__main__':
    sys.exit(main())
