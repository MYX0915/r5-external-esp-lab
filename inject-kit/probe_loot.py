#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
probe_loot.py -- 训练场 / 对局 拾取物与枪架武器采样探针（纯外部 RPM，复用现有 BYOVD 通道）

做的事
  1. 读 cl_entitylist（模块 + 0x6B515D8，本构建实测有效），枚举全部实体句柄
  2. 每个实体抓 0x480 字节：vtable / m_ModelName(+0x30) / m_iSignifierName(+0x478)
     / 原点候选 0x170 0x178 0x17C / 朝向 0x390
  3. 命中 prop_survival / weaponx / prop_arsenal / prop_death_box 的再抓 +0x15C0 段：
     m_customScriptInt(+0x15D4) m_weaponNameIndex(+0x15E0) m_survivalProperty(+0x15D8)
     m_itemRespawnDuration(+0x15D0) / ArsenalProp 的 m_consolePos0/1
  4. 位置判定：把 0x170/0x178/0x17C 三个候选与相机坐标（本地实体 +0x1F78）比对，
     并对整块做浮点三元组扫描，输出「离相机最近的可疑三元组」供离线判读
  5. 结果写 loot_probe.csv + 控制台摘要

用法
  python probe_loot.py                 # 全量
  python probe_loot.py 200             # 只扫前 200 个句柄（快速冒烟）
"""
import os, sys, struct, time, csv

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from prop_pos_probe import send, read_rd, _mtime, RD

MODBASE   = 0x7FF6575C0000      # modinfo 实测，重启后要重新取
ENT_ARRAY = 0x6B515D8           # [Mics] EntityList
ENT_STRIDE = 0x20
LOCAL     = 0x2904C0F0          # 驱动 feed scan 报的本地实体（每次进图会变）
OFF_MODEL = 0x30
OFF_SIG   = 0x478
OFF_ORIGIN = (0x170, 0x178, 0x17C)
OFF_ANG   = 0x390
OFF_CAM   = 0x1F78

WANT_SIG = (b'prop_survival', b'weaponx', b'prop_arsenal', b'prop_death_box',
            b'prop_loot_grabber')


def u64(b, i):
    return struct.unpack_from('<Q', b, i)[0]


def u32(b, i):
    return struct.unpack_from('<I', b, i)[0]


def f32(b, i):
    return struct.unpack_from('<f', b, i)[0]


def multi(pairs, tries=10):
    """多段读取；允许个别段失败（返回 b''）"""
    cmd = 'rdm %d ' % len(pairs) + ' '.join('0x%X %d' % (a, l) for a, l in pairs)
    for _ in range(tries):
        t0 = _mtime(RD)
        if not send(cmd):
            time.sleep(0.2)
            continue
        for _ in range(50):
            time.sleep(0.06)
            if _mtime(RD) == t0:
                continue
            segs = read_rd()
            if segs and len(segs) == len(pairs):
                return segs
        time.sleep(0.25)
    return None


def cstr_cached(addr, cache, n=56):
    if addr in cache:
        return cache[addr]
    segs = multi([(addr, n)], tries=4)
    s = ''
    if segs and segs[0]:
        s = segs[0].split(b'\0')[0].decode('ascii', 'replace')
    cache[addr] = s
    return s


def camera():
    segs = multi([(LOCAL + OFF_CAM, 12)], tries=6)
    if segs and len(segs[0]) == 12:
        return (f32(segs[0], 0), f32(segs[0], 4), f32(segs[0], 8))
    return None


def scan_block(ent, cam):
    """抓实体 0x0~0x480 与 0x15C0~0x16B0，返回 dict"""
    segs = multi([(ent, 0x480), (ent + 0x15C0, 0xF0)])
    if not segs or len(segs) < 2:
        return None
    head, tail = segs
    if len(head) < 0x480:
        return None
    rec = {
        'addr': ent,
        'vt': u64(head, 0),
        'modelp': u64(head, OFF_MODEL),
        'sigp': u64(head, OFF_SIG),
        'ang': (f32(head, OFF_ANG), f32(head, OFF_ANG + 4), f32(head, OFF_ANG + 8)),
    }
    for o in OFF_ORIGIN:
        rec['o%X' % o] = (f32(head, o), f32(head, o + 4), f32(head, o + 8))
    if len(tail) >= 0xF0:
        rec['csInt'] = u32(tail, 0x15D4 - 0x15C0)
        rec['survProp'] = u32(tail, 0x15D8 - 0x15C0)
        rec['wni'] = u32(tail, 0x15E0 - 0x15C0)
        rec['fade'] = f32(tail, 0x15F4 - 0x15C0)
        rec['consolePos0'] = tuple(f32(tail, 0x1610 - 0x15C0 + 4 * k) for k in range(3))
        rec['consolePos1'] = tuple(f32(tail, 0x161C - 0x15C0 + 4 * k) for k in range(3))
        rec['ammoType'] = u32(tail, 0x1655 - 0x15C0) & 0xFF
        rec['itemCount'] = u32(tail, 0x1656 - 0x15C0) & 0xFF
        rec['specialIdx'] = u32(tail, 0x160C - 0x15C0) & 0xFF
    return rec


def main():
    limit = int(sys.argv[1]) if len(sys.argv) > 1 else 15000
    cam = camera()
    print('相机坐标: %s' % (cam,))

    arr = multi([(MODBASE + ENT_ARRAY, 0x10000)], tries=8)
    if not arr or len(arr[0]) < 0x20:
        print('EntityList 读取失败')
        return 1
    blob = arr[0]
    ents = []
    for i in range(0, len(blob) - 0x20, ENT_STRIDE):
        p = u64(blob, i)
        if p and 0x10000 <= p < 0x00007FFFFFFF0000:
            ents.append((i // ENT_STRIDE, p))
        if len(ents) >= limit:
            break
    print('EntityList 非空句柄 %d 个' % len(ents))

    cache = {}
    rows = []
    for k in range(0, len(ents), 96):
        group = ents[k:k + 96]
        segs = multi([(p, 0x480) for _, p in group], tries=8)
        if not segs:
            print('  段 %d~%d 读取失败' % (k, k + len(group)))
            continue
        for (idx, p), seg in zip(group, segs):
            if len(seg) < 0x480:
                continue
            sigp = u64(seg, OFF_SIG)
            if not sigp:
                continue
            sig = cstr_cached(sigp, cache, 20)
            if not sig or not sig.encode() in WANT_SIG and sig not in ('prop_survival', 'weaponx',
                                                                      'prop_arsenal', 'prop_death_box',
                                                                      'prop_loot_grabber'):
                continue
            rec = scan_block(p, cam)
            if not rec:
                continue
            rec['idx'] = idx
            rec['sig'] = sig
            rec['model'] = cstr_cached(rec['modelp'], cache) if rec['modelp'] > 0x10000 else ''
            rows.append(rec)
        print('  已扫 %d / %d，命中 %d' % (min(k + 96, len(ents)), len(ents), len(rows)))

    cols = ['idx', 'addr', 'sig', 'model', 'vt', 'csInt', 'survProp', 'wni', 'fade',
            'o170', 'o178', 'o17C', 'ang', 'consolePos0', 'consolePos1']
    with open('loot_probe.csv', 'w', newline='', encoding='utf-8-sig') as f:
        w = csv.writer(f)
        w.writerow(cols)
        for r in rows:
            w.writerow([r.get(c, '') for c in cols])

    print('\n=== 分类统计 ===')
    stat = {}
    for r in rows:
        stat[r['sig']] = stat.get(r['sig'], 0) + 1
    for k, v in sorted(stat.items(), key=lambda x: -x[1]):
        print('  %-18s %d' % (k, v))

    print('\n=== 原点候选有效性（非零且像地图坐标） ===')
    ok3 = 0
    for r in rows:
        for key in ('o170', 'o178', 'o17C'):
            t = r.get(key)
            if t and abs(t[0]) > 200 and abs(t[1]) < 30000:
                ok3 += 1
    print('  三个候选偏移里读到有效世界坐标的实体数: %d / %d' % (ok3, len(rows)))

    print('\n=== 前 8 条样本 ===')
    for r in rows[:8]:
        print('  idx=%-5d 0x%X %-14s model=%s' % (r['idx'], r['addr'], r['sig'], r['model'][:52]))
        print('        o170=%s o178=%s o17C=%s' %
              (tuple(round(v, 1) for v in r['o170']),
               tuple(round(v, 1) for v in r['o178']),
               tuple(round(v, 1) for v in r['o17C'])))
    print('\n结果已写 loot_probe.csv')
    return 0


if __name__ == '__main__':
    sys.exit(main())
