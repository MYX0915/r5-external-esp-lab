#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
chase2.py -- prop_survival 世界变换溯源：两层指针下钻 + 反向引用扫描

背景（本构建实测）
  · 实体对象 = 0x1610 字节，内部无世界原点、无内联 3x4 cframe；
  · 变换应由外部场景/渲染节点持有 ⇒ 沿实体内部指针下钻，找「正交 3x3 + 地图量级平移」的 cframe。

驱动回包注意
  失败的段只写 len 不写数据（源码写 len，got 才写 body），
  所以批量解析必须用「常量段长 + 试探」的方式还原边界，否则整批错位。

用法
  python chase2.py 3          # 对前 3 个 prop_survival 做两层下钻
"""
import os, sys, struct, math, time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from prop_pos_probe import send, _mtime, RD

MODBASE = 0x7FF6575C0000
LOCAL   = 0x2904C0F0
OFF_CAM = 0x1F78


# ---------------- 回包解析：常量段长 O(n) 还原 ----------------

def read_blob():
    try:
        with open(RD, 'rb') as f:
            return f.read()
    except OSError:
        return None


def parse_uniform(blob, seglen):
    """所有段请求长度相同 => 用「下一个 len 是否等于 seglen」判定该段是否读成功"""
    if len(blob) < 8 or blob[:4] != b'RD01':
        return None
    n = struct.unpack_from('<I', blob, 4)[0]
    segs, p = [], 8
    for _ in range(n):
        if p + 4 > len(blob):
            break
        ln = struct.unpack_from('<I', blob, p)[0]
        p += 4
        if ln != seglen:
            segs.append(b'')            # 长度字段被别的数据覆盖，判失败
            continue
        # 试探 1：完整数据
        if p + ln + 4 <= len(blob) and struct.unpack_from('<I', blob, p + ln)[0] == seglen:
            segs.append(blob[p:p + ln]); p += ln; continue
        # 试探 2：数据为空（读失败）
        if p + 4 <= len(blob) and struct.unpack_from('<I', blob, p)[0] == seglen:
            segs.append(b''); continue
        # 试探 3：最后一段
        if p + ln <= len(blob) and blob[p:p + ln][:4] != b'\0\0\0\0' or p + ln == len(blob):
            segs.append(blob[p:p + ln]); p += ln; continue
        segs.append(b''); continue
    return segs


def multi(pairs, tries=12):
    """pairs 必须等长（调用方保证）"""
    seglen = pairs[0][1]
    assert all(l == seglen for _, l in pairs)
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
            segs = parse_uniform(read_blob(), seglen)
            if segs is not None and len(segs) == len(pairs):
                return segs
        time.sleep(0.25)
    return None


# ---------------- 判定 ----------------

def f32(b, i):
    return struct.unpack_from('<f', b, i)[0]


def u64(b, i):
    return struct.unpack_from('<Q', b, i)[0]


def cframe_at(b, o, tol=0.03, big=500.0):
    """检查 b[o..o+48) 是否是 3x4 cframe（9 个正交单位向量 + 3 个平移）"""
    if o + 48 > len(b):
        return None
    m = [f32(b, o + 4 * k) for k in range(12)]
    if any(v != v or abs(v) > 1e6 for v in m):
        return None
    ax, ay, az = m[0:3], m[3:6], m[6:9]
    ls = [math.sqrt(sum(v * v for v in a)) for a in (ax, ay, az)]
    if any(abs(l - 1.0) > tol for l in ls):
        return None
    dot = lambda p, q: sum(a * b2 for a, b2 in zip(p, q))
    if abs(dot(ax, ay)) > tol or abs(dot(ax, az)) > tol or abs(dot(ay, az)) > tol:
        return None
    t = m[9:12]
    if max(abs(v) for v in t) < big:
        return None
    return t


def find_cframes(b, big=500.0):
    out = []
    for o in range(0, len(b) - 48, 4):
        t = cframe_at(b, o, big=big)
        if t:
            out.append((o, t))
    return out


def readable_ptr(v):
    return 0x10000 <= v < 0x00007FFFFFFF0000 and (v & 7) == 0


# ---------------- 主流程 ----------------

def camera():
    segs = multi([(LOCAL + OFF_CAM, 12)], tries=8)
    if segs and segs[0]:
        b = segs[0]
        return (f32(b, 0), f32(b, 4), f32(b, 8))
    return None


def get_props(limit=3):
    """从上一轮 loot 扫描结果里拿 prop_survival 地址；没有再现场扫"""
    path = r'C:\ProgramData\sc_loot.txt'
    addrs = []
    if os.path.exists(path):
        with open(path, 'r', errors='replace') as f:
            for line in f:
                parts = line.split()
                if len(parts) > 1 and parts[1] == 'prop_survival' and parts[0].startswith('0x'):
                    addrs.append(int(parts[0], 16))
    return addrs[:limit]


def chase(ent, cam, depth=2, dump_dir='blobs'):
    os.makedirs(dump_dir, exist_ok=True)
    seen = set()
    frontier = [('ent', 0, ent)]
    hits = []
    for d in range(depth + 1):
        nextf = []
        # 一层：先读每个节点本体 0x600
        pend = [(tag, off, a) for tag, off, a in frontier if a not in seen][:80]
        for tag, off, a in pend:
            seen.add(a)
        if not pend:
            break
        CH = 0x600
        for i in range(0, len(pend), 64):
            grp = pend[i:i + 64]
            segs = multi([(a, CH) for _, _, a in grp], tries=8)
            if not segs:
                print('    [d%d] 段 %d 读取失败' % (d, i))
                continue
            for (tag, off, a), blk in zip(grp, segs):
                if not blk:
                    continue
                with open(os.path.join(dump_dir, 'l%d_%X.bin' % (d, a)), 'wb') as f:
                    f.write(blk)
                for co, t in find_cframes(blk):
                    dist = math.sqrt(sum((t[k] - cam[k]) ** 2 for k in range(3))) if cam else -1
                    print('  ★ d%d %s+0x%X (0x%X) +0x%X  t=(%.2f, %.2f, %.2f)  离相机 %.1f'
                          % (d, tag, off, a, co, t[0], t[1], t[2], dist))
                    hits.append((d, tag, off, a, co, t, dist))
                if d < depth:
                    for po in range(0, len(blk) - 8, 8):
                        v = u64(blk, po)
                        if readable_ptr(v) and v not in seen:
                            nextf.append(('0x%X+0x%X' % (a, po), po, v))
                            if len(nextf) >= 96:
                                break
        frontier = nextf[:96]
        print('  d%d 完成，扩散出 %d 个新指针' % (d, len(frontier)))
    return hits


if __name__ == '__main__':
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 3
    cam = camera()
    print('相机 = %s' % (cam,))
    props = get_props(n)
    print('目标 prop_survival: %s' % [hex(a) for a in props])
    allhits = []
    for e in props:
        print('\n=== 0x%X 两层下钻 ===' % e)
        allhits += chase(e, cam)
    print('\n共找到 %d 个带世界平移的 cframe' % len(allhits))
