#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
register_validate.py -- 配准的「阳性对照 + 随机基线 + 真数据」三段验证

为什么要这一步
  上一轮真数据报了 2 个「3/84 内点」的候选，这种量级完全可能是偶然命中。
  没有阳性对照，就无法说明「检测器能不能找到真字段」，也就无法解释负结果。

三段
  ① 阳性对照：往快照副本里注入一份已知坐标（6 个 prop_survival = 标记点 + 固定平移），
     看检测器能否报出正确偏移与平移
  ② 随机基线：把真数据的三元组随机打乱 N 次，统计「达到内点阈值」的假阳性率
  ③ 真数据：在与①②相同的判据下跑，只有显著高于基线才算发现

用法
  python tools/register_validate.py --snap artifacts/live-snapshot
"""
import argparse, json, os, sys
import numpy as np
from scipy.spatial import cKDTree

OBJ = 0x1610
OFF_FIELD = 0x0A00          # 注入用的偏移（避开已知字段）
TRUE_T = np.array([-2300.0, 480.0, 1595.0])
PROP_SIGS = ('prop_survival', 'prop_arsenal', 'prop_dynamic', 'prop_loot_grabber', 'info_target')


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


def register(F, ents_idx, M, tree, tol, need, shuf=False, rng=None):
    """在 F 的所有偏移上找满足判据的平移配准"""
    res = []
    for off_word in range(OBJ // 4 - 3):
        V = F[ents_idx, off_word:off_word + 3]
        ok = np.isfinite(V).all(axis=1) & (np.abs(V) < 60000).all(axis=1)
        if ok.sum() < need:
            continue
        V = V[ok]
        if len(np.unique(np.round(V, 3), axis=0)) < 2:
            continue
        if shuf:
            V = V[rng.permutation(len(V))]
        order = np.argsort(-np.abs(V).max(axis=1))[:3]
        T = np.concatenate([V[ai][None, :] - M for ai in order], axis=0)
        W = V[None, :, :] - T[:, None, :]
        d, idx = tree.query(W.reshape(-1, 3))
        d = d.reshape(T.shape[0], -1); idx = idx.reshape(T.shape[0], -1)
        inl = d <= tol
        cnt = inl.sum(axis=1); b = cnt.argmax()
        if cnt[b] < need:
            continue
        sel = idx[b][inl[b]]
        if len(np.unique(sel)) < cnt[b]:
            continue
        rms = float(np.sqrt((d[b][inl[b]] ** 2).mean()))
        if rms > tol * 0.5:
            continue
        res.append((int(cnt[b]), off_word * 4, tuple(np.round(T[b], 1)), round(rms, 2)))
    res.sort(key=lambda x: -x[0])
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--snap', default='artifacts/live-snapshot')
    ap.add_argument('--tol', type=float, default=60.0)
    ap.add_argument('--need', type=int, default=5)
    ap.add_argument('--shuffles', type=int, default=20)
    a = ap.parse_args()

    mani, ents, F, mnames, M = load(a.snap)
    tree = cKDTree(M)
    prop_idx = [i for i, e in enumerate(ents) if e['signifier'] in PROP_SIGS]
    print('快照 %s  实体 %d（物资类 %d）  参照点 %d'
          % (mani['captured_at'], len(ents), len(prop_idx), len(M)))
    print('判据：内点 ≥ %d，一对一，rms ≤ %.0f' % (a.need, a.tol * 0.5))

    # ---- ① 阳性对照 ----
    F2 = F.copy()
    picks = [prop_idx[i] for i in range(0, len(prop_idx), max(1, len(prop_idx) // 6))][:6]
    for j, pi in enumerate(picks):
        m = M[(j * 13) % len(M)]
        F2[pi, OFF_FIELD // 4: OFF_FIELD // 4 + 3] = m + TRUE_T
    print('\n① 阳性对照：向 %d 个物资实体注入 0x%X 处的坐标（T=%.0f,%.0f,%.0f）'
          % (len(picks), OFF_FIELD, *TRUE_T))
    r = register(F2, prop_idx, M, tree, a.tol, a.need)
    if r:
        for c in r[:3]:
            print('   → 检出 偏移 0x%X  内点 %d  T=%s  rms=%.2f' % (c[1], c[0], c[2], c[3]))
        ok = any(c[1] == OFF_FIELD for c in r)
        print('   %s' % ('✅ 检测器有效（报出了注入的偏移）' if ok else '⚠ 报出了候选但不是注入偏移，需检查'))
    else:
        print('   ❌ 检测器漏检 —— 说明判据过严，负结果不可信')

    # ---- ② 随机基线 ----
    print('\n② 随机基线：%d 次打乱' % a.shuffles)
    rng = np.random.default_rng(1234)
    hits = 0
    best = 0
    for _ in range(a.shuffles):
        rr = register(F, prop_idx, M, tree, a.tol, a.need, shuf=True, rng=rng)
        if rr:
            hits += 1
            best = max(best, rr[0][0])
    print('   出现候选的次数 %d/%d，最高内点 %d' % (hits, a.shuffles, best))

    # ---- ③ 真数据 ----
    print('\n③ 真数据（同一判据）')
    r = register(F, prop_idx, M, tree, a.tol, a.need)
    if not r:
        print('   通过判据的候选：0 个')
        print('   结论：**证据不足** —— 本快照 / 0x%X / 4B 对齐 float32 / 单层对象内未发现坐标字段' % OBJ)
    else:
        for c in r[:5]:
            print('   候选 偏移 0x%X  内点 %d  T=%s  rms=%.2f' % (c[1], c[0], c[2], c[3]))
        print('   结论：候选需第二份快照复现同一偏移与同一 T 才能定论')
    return 0


if __name__ == '__main__':
    sys.exit(main())
