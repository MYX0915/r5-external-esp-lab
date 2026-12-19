#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
live_check.py -- 用「静态刷点表」当 ground truth，在活体实体内存里反查坐标字段

思路（这是之前做不到的一步）：
  以前没有参照物，只能在实体内瞎扫 float 三元组，全是噪声；
  现在手上有地图静态刷点坐标，可以「拿已知坐标去找它在实体里的位置」——
  对每个实体，扫它的 0x1610 字节，看有没有任意 4 字节偏移处的三元组落在某个刷点附近。

build 26772072 的 RVA（新表）：
  EntityList       module + 0x6B53758      （数组本身就在这个地址）
  LocalPlayer      module + 0x3EAE768      （存实体指针）
  highlightSetting module + 0x72C0840

用法
  python tools/live_check.py --mb 0x7FF794C60000 \
      --json artifacts/retail-map/training-supplies-coordinates.json \
      --tol 60
"""
import argparse, json, math, os, struct, sys

INJECT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'inject-kit')
sys.path.insert(0, os.path.abspath(INJECT))
from prop_pos_probe import rdm          # noqa: E402
from chase2 import multi                # noqa: E402

RVA_ENTITY_LIST = 0x6B53758
RVA_LOCAL_PLAYER = 0x3EAE768
ENT_STRIDE = 0x20
OFF_SIG = 0x478
OFF_MODEL = 0x30
OFF_CAM = 0x1F78
OFF_ANG = 0x1F84
OBJ_SIZE = 0x1610


def f32(b, i):
    return struct.unpack_from('<f', b, i)[0]


def u64(b, i):
    return struct.unpack_from('<Q', b, i)[0]


def u32(b, i):
    return struct.unpack_from('<I', b, i)[0]


def cstr(addr, n=48):
    b = rdm(addr, n)
    if not b:
        return ''
    return b.split(b'\0')[0].decode('ascii', 'replace')


def load_markers(path):
    d = json.load(open(path, encoding='utf-8'))
    pts = []
    for m in d.get('point_markers', []):
        p = m.get('position')
        if p and len(p) == 3:
            pts.append((m.get('marker', '?'), tuple(p)))
    for a in d.get('regions', []) or []:
        for key in ('start', 'end'):
            v = a.get(key)
            if isinstance(v, list) and len(v) == 3:
                pts.append((a.get('marker', '?') + '.' + key, tuple(v)))
    return d, pts


def scan_triples(blob, markers, tol):
    """返回 [(off, (x,y,z), 最近标记名, 距离)]"""
    out = []
    for o in range(0, len(blob) - 12, 4):
        t = (f32(blob, o), f32(blob, o + 4), f32(blob, o + 8))
        if any(v != v or abs(v) > 60000.0 for v in t):
            continue
        if abs(t[0]) < 100.0:          # 地图坐标 X 都在几千量级，先粗筛
            continue
        best = None
        for name, mp in markers:
            d = math.dist(t, mp)
            if d <= tol and (best is None or d < best[1]):
                best = (name, d)
        if best:
            out.append((o, t, best[0], best[1]))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--mb', required=True)
    ap.add_argument('--json', required=True)
    ap.add_argument('--tol', type=float, default=60.0)
    ap.add_argument('--limit', type=int, default=1200)
    a = ap.parse_args()

    mb = int(a.mb, 16)
    meta, markers = load_markers(a.json)
    print('地图 %s  静态标记 %d 个  build %s'
          % (meta.get('map'), len(markers), meta.get('steam_build_id')))
    for name, p in markers[:5]:
        print('   %-18s (%.1f, %.1f, %.1f)' % (name, p[0], p[1], p[2]))

    # ---- 本地玩家 / 相机 ----
    lp = rdm(mb + RVA_LOCAL_PLAYER, 8)
    local = u64(lp, 0) if lp else 0
    print('\n本地实体 = 0x%X' % local)
    cam = ang = None
    if local and 0x10000 < local < 0x00007FFFFFFF0000:
        b = rdm(local + OFF_CAM, 24)
        if b and len(b) == 24:
            cam = (f32(b, 0), f32(b, 4), f32(b, 8))
            ang = (f32(b, 12), f32(b, 16), f32(b, 20))
            print('相机 = (%.2f, %.2f, %.2f)   视角 = (%.2f, %.2f, %.2f)' % (cam + ang))
            # 离哪个静态标记最近
            best = min(((math.dist(cam, p), n) for n, p in markers), default=(0, '-'))
            print('离相机最近的静态标记: %s  %.1f 单位' % (best[1], best[0]))

    # ---- 实体表 ----
    head = rdm(mb + RVA_ENTITY_LIST, 0x8000)
    if not head:
        print('EntityList 读取失败')
        return 1
    ents = []
    for i in range(0, len(head) - ENT_STRIDE, ENT_STRIDE):
        p = u64(head, i)
        if 0x10000 < p < 0x00007FFFFFFF0000 and (p & 7) == 0:
            ents.append((i // ENT_STRIDE, p))
    print('\nEntityList 非空 %d 个（扫了 %d 字节）' % (len(ents), len(head)))

    # 先读每实体头 0x480，取 sig/model（按批读，避免每实体一次往返）
    info = []
    CH = 0x480
    for k in range(0, len(ents), 48):
        grp = ents[k:k + 48]
        segs = multi([(p, CH) for _, p in grp], tries=6)
        if not segs:
            continue
        for (idx, p), b in zip(grp, segs):
            if not b or len(b) < CH:
                continue
            sigp = u64(b, OFF_SIG)
            modelp = u64(b, OFF_MODEL)
            sig = cstr(sigp, 24) if 0x10000 < sigp < 0x00007FFFFFFF0000 else ''
            mdl = cstr(modelp, 64) if 0x10000 < modelp < 0x00007FFFFFFF0000 else ''
            if not sig and not mdl:
                continue
            info.append({'idx': idx, 'addr': p, 'sig': sig, 'model': mdl})
        if len(info) >= a.limit:
            break
    print('有名字的实体 %d 个' % len(info))

    # 分类统计
    from collections import Counter
    for name, cnt in Counter(e['sig'] for e in info if e['sig']).most_common(12):
        print('   sig %-24s %d' % (name, cnt))

    # ---- 关键：在实体里反查静态坐标 ----
    print('\n=== 在实体内存里反查静态标记坐标（容差 %.0f）===' % a.tol)
    hits = 0
    cand = [e for e in info if e['sig'] or 'weapon' in e['model'].lower()
            or 'loot' in e['model'].lower() or 'ammo' in e['sig'].lower()]
    print('待查实体 %d 个' % len(cand))
    for k in range(0, len(cand), 32):
        grp = cand[k:k + 32]
        segs = multi([(e['addr'], OBJ_SIZE) for e in grp], tries=6)
        if not segs:
            continue
        for e, blob in zip(grp, segs):
            if not blob or len(blob) < OBJ_SIZE:
                continue
            ms = scan_triples(blob, markers, a.tol)
            if not ms:
                continue
            hits += 1
            print('  ★ 0x%X idx=%-5d sig=%-16s model=%s'
                  % (e['addr'], e['idx'], e['sig'] or '-', (e['model'] or '-')[:46]))
            for off, t, name, d in ms[:4]:
                print('       +0x%04X (%.2f, %.2f, %.2f)  ≈ %s  d=%.1f' % (off, t[0], t[1], t[2], name, d))
    print('\n命中实体 %d 个' % hits)
    return 0


if __name__ == '__main__':
    sys.exit(main())
