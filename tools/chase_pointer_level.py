#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
chase_pointer_level.py -- 沿实体内部指针下钻一层，用同一套严格判据找坐标字段

对「指针偏移 O × 目标块内偏移 T」这个二维空间做搜索：
  1. 按 O 分组：同一偏移处的指针，在 344 个实体上各指向一个子对象（块 0x800）
  2. 对每组 (O, T)：把各实体子对象在 T 处的三元组拼成矩阵 → 预筛（分布须与点云同量级）
  3. 预筛通过 → KD-tree 平移配准（枚举 T_shift，判内点/一对一/rms）
  4. 阳性对照：把注入的坐标塞进内存副本，验证同一条流水线能检出

用法
  python tools/chase_pointer_level.py --snap artifacts/live-snapshot-3 --max-o 24
"""
import argparse, json, os, sys
import numpy as np
from scipy.spatial import cKDTree

OBJ = 0x1610
BLK = 0x800
SIGS = ('prop_survival', 'prop_arsenal', 'weaponx', 'prop_dynamic')

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
sys.path.insert(0, os.path.join(ROOT, 'inject-kit'))
from chase2 import multi     # noqa: E402


def heap_ptr(v):
    return 0x10000 < v < 0x00007FF000000000 and (v & 7) == 0


def load_snap(snap):
    mani = json.load(open(os.path.join(snap, 'manifest.json'), encoding='utf-8'))
    ents, blobs = [], []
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
        blobs.append(b)
    mkj = json.load(open(os.path.join(snap, 'static', 'markers.json'), encoding='utf-8'))
    pts = []
    for m in mkj.get('point_markers', []):
        p = m.get('position')
        if p and len(p) == 3:
            pts.append([float(v) for v in p])
    for r in mkj.get('regions', []) or []:
        for k in ('start', 'end'):
            v = r.get(k)
            if v and len(v) == 3:
                pts.append([float(x) for x in v])
    return mani, ents, blobs, np.array(pts, dtype=np.float64)


def group_pointers(ents, blobs):
    """按指针偏移 O 分组：{O: [(entity_index, target_addr), ...]}"""
    groups = {}
    for i, (r, b) in enumerate(zip(ents, blobs)):
        ent_addr = int(r['addr'], 16)
        for o in range(0, OBJ - 8, 8):
            v = int.from_bytes(b[o:o + 8], 'little')
            if not heap_ptr(v):
                continue
            if ent_addr <= v < ent_addr + OBJ:      # 自指/内部，跳过
                continue
            groups.setdefault(o, []).append((i, v))
    return groups


def fetch_blocks(pairs):
    """pairs=[(i, addr)] → {i: np.ndarray(float32 view)}；失败的不返回"""
    out = {}
    for k in range(0, len(pairs), 96):
        grp = pairs[k:k + 96]
        segs = multi([(a, BLK) for _, a in grp], tries=5)
        if not segs:
            continue
        for (i, _a), b in zip(grp, segs):
            if b and len(b) == BLK:
                out[i] = np.frombuffer(b, dtype='<f4', count=BLK // 4).astype(np.float64)
    return out


def prefilter(V, mstd):
    if len(V) < 20:
        return False
    V = np.nan_to_num(V, nan=0.0, posinf=0.0, neginf=0.0)
    if len(np.unique(np.round(V, 2), axis=0)) < 20:
        return False
    if np.median(np.abs(V[:, 0])) < 500 and np.median(np.abs(V[:, 1])) < 500:
        return False
    r = (V.std(axis=0) + 1e-9) / mstd
    return bool(0.2 <= r.min() and r.max() <= 5.0)


def register(Vs, M, tree, tol, need):
    res = []
    for T_off, V in Vs.items():
        if len(V) < need:
            continue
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
        res.append((int(cnt[b]), T_off, tuple(np.round(T[b], 1)), round(rms, 2), len(V)))
    res.sort(key=lambda x: -x[0])
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--snap', default='artifacts/live-snapshot-3')
    ap.add_argument('--max-o', type=int, default=24)
    ap.add_argument('--tol', type=float, default=60.0)
    ap.add_argument('--need', type=int, default=20)
    a = ap.parse_args()

    mani, ents, blobs, M = load_snap(a.snap)
    tree = cKDTree(M)
    mstd = M.std(axis=0)
    print('快照 %s  实体 %d  参照点 %d  std=(%.0f,%.0f,%.0f)'
          % (mani['captured_at'], len(ents), len(M), *mstd))

    groups = group_pointers(ents, blobs)
    cand_o = sorted(((len(v), o) for o, v in groups.items()), reverse=True)[:a.max_o]
    print('指针偏移候选 %d 个（按命中实体数）：%s'
          % (len(cand_o), ['0x%X:%d' % (o, n) for n, o in cand_o[:12]]))

    found = []
    control_done = False
    for n_ptr, o in cand_o:
        pairs = groups[o]
        blocks = fetch_blocks(pairs)
        if len(blocks) < 20:
            print('  偏移 0x%X：可读块 %d，跳过' % (o, len(blocks)))
            continue
        stack = np.stack([blocks[i] for i in sorted(blocks)])

        # 阳性对照：只在第一个可用的 O 上做一次，验证 (O,T) 流水线能检出真字段
        if not control_done:
            control_done = True
            TINJ = 0x400
            T_TRUE = np.array([-2300.0, 480.0, 1595.0])
            ctrl = stack.copy()
            for j in range(min(40, len(ctrl))):
                ctrl[j, TINJ // 4: TINJ // 4 + 3] = M[(j * 5) % len(M)] + T_TRUE
            Vc = ctrl[:, TINJ // 4: TINJ // 4 + 3]
            okc = prefilter(Vc, mstd)
            hc = register({TINJ: Vc}, M, tree, a.tol, a.need) if okc else []
            print('  阳性对照 @0x%X：预筛 %s，检出 %s'
                  % (o, '通过' if okc else '未通过',
                     ('偏移 0x%X 内点 %d T=%s rms=%.2f' % (hc[0][1], hc[0][0], hc[0][2], hc[0][3]))
                     if hc else '无'))

        # 扫目标块内的偏移 T
        cand_T = {}
        for tw in range(0, BLK // 4 - 3):
            V = stack[:, tw:tw + 3]
            ok = np.isfinite(V).all(axis=1) & (np.abs(V) < 60000).all(axis=1)
            V = V[ok]
            if prefilter(V, mstd):
                cand_T[tw * 4] = V
        hits = register(cand_T, M, tree, a.tol, a.need) if cand_T else []
        print('  偏移 0x%X：块 %d，预筛通过 %d 个 T，配准候选 %d'
              % (o, len(blocks), len(cand_T), len(hits)))
        for h in hits[:3]:
            print('     ★ ent+0x%X -> 块 +0x%X  内点 %d/%d  T=%s rms=%.2f'
                  % (o, h[1], h[0], h[4], h[2], h[3]))
        found += [(o,) + h for h in hits]

    print('\n=== 合并结果：%d 个候选 ===' % len(found))
    if not found:
        print('  结论：证据不足（本快照 / 一层指针 / 块 0x%X / 4B float32）' % BLK)
    return 0


if __name__ == '__main__':
    sys.exit(main())
