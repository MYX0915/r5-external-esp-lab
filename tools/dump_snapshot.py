#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
dump_snapshot.py -- 把当前场景的实体对象抓成**离线快照**（二进制 + 清单）

产物目录 artifacts/live-snapshot/
  manifest.json      快照元信息：模块基址、关卡、相机、本地实体、每个实体的元数据
  entities/*.bin     每个实体对象的原始字节（默认 0x1610）
  static/markers.json 静态刷点表副本（作为配准参照）
  README.md          快照格式与适用边界

用法
  python tools/dump_snapshot.py --mb 0x7FF794C60000
"""
import argparse, hashlib, json, os, shutil, struct, sys, time

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
sys.path.insert(0, os.path.join(ROOT, 'inject-kit'))
from prop_pos_probe import rdm      # noqa: E402
from chase2 import multi            # noqa: E402

RVA_ENTITY_LIST = 0x6B53758
RVA_LOCAL = 0x3EAE768
RVA_LEVELNAME = 0x365A514
OBJ = 0x1610
OFF_SIG, OFF_MODEL, OFF_SCRIPT = 0x478, 0x30, 0x590


def u64(b, i):
    return struct.unpack_from('<Q', b, i)[0]


def cstr_bytes(raw):
    return raw.split(b'\x00')[0].decode('ascii', 'replace')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--mb', required=True)
    ap.add_argument('--out', default=os.path.join(ROOT, 'artifacts', 'live-snapshot'))
    ap.add_argument('--scan', type=lambda s: int(s, 0), default=0x200000,
                    help='实体表扫描字节数（默认 0x200000）')
    a = ap.parse_args()

    # 字符串指针缓存：同类实体的 sig / model 指针是复用的，避免每实体一次往返
    scache = {}

    def cstr_at(addr, n=96):
        if addr in scache:
            return scache[addr]
        b = rdm(addr, n)
        s = cstr_bytes(b) if b else ''
        scache[addr] = s
        return s

    mb = int(a.mb, 16)
    out = a.out
    os.makedirs(os.path.join(out, 'entities'), exist_ok=True)
    os.makedirs(os.path.join(out, 'static'), exist_ok=True)

    # ---- 元信息 ----
    lvl = rdm(mb + RVA_LEVELNAME, 64)
    level = cstr_bytes(lvl) if lvl else ''
    lp = rdm(mb + RVA_LOCAL, 8)
    local = u64(lp, 0) if lp else 0
    cam = None
    if local:
        b = rdm(local + 0x1F78, 24)
        if b and len(b) == 24:
            cam = list(struct.unpack('<6f', b))
    print('level=%s  local=0x%X  cam=%s' % (level, local, cam))

    # ---- 实体枚举 ----
    head = rdm(mb + RVA_ENTITY_LIST, a.scan)
    if not head:
        print('EntityList 读取失败')
        return 1
    ents = []
    for i in range(0, len(head) - 0x20, 0x20):
        p = u64(head, i)
        if 0x10000 < p < 0x00007FFFFFFF0000 and (p & 7) == 0:
            ents.append((i // 0x20, p))
    print('非空实体 %d 个' % len(ents))

    # ---- 批量抓对象 ----
    records = []
    for k in range(0, len(ents), 32):
        grp = ents[k:k + 32]
        segs = multi([(p, OBJ) for _, p in grp], tries=6)
        if not segs:
            continue
        for (idx, p), blob in zip(grp, segs):
            if not blob or len(blob) < OBJ:
                continue
            sigp = u64(blob, OFF_SIG)
            modelp = u64(blob, OFF_MODEL)
            sig = script = model = ''
            if 0x10000 < sigp < 0x00007FFFFFFF0000:
                sig = cstr_at(sigp, 32)
            if 0x10000 < modelp < 0x00007FFFFFFF0000:
                model = cstr_at(modelp, 96)
            script = cstr_bytes(blob[OFF_SCRIPT:OFF_SCRIPT + 32])

            # 只留「有名字的」实体，减少噪声
            if not (sig or script or model):
                continue

            fn = 'e%04d_%X.bin' % (idx, p)
            path = os.path.join('entities', fn)
            with open(os.path.join(out, path), 'wb') as f:
                f.write(blob)
            records.append({
                'index': idx, 'addr': '0x%X' % p, 'file': path, 'size': len(blob),
                'signifier': sig, 'scriptName': script, 'model': model,
                'sha256': hashlib.sha256(blob).hexdigest()[:16],
            })
        print('  已抓 %d / %d' % (min(k + 32, len(ents)), len(ents)))

    # ---- 静态参照 ----
    src = os.path.join(ROOT, 'artifacts', 'retail-map', 'training-supplies-coordinates.json')
    if os.path.exists(src):
        shutil.copy(src, os.path.join(out, 'static', 'markers.json'))

    manifest = {
        'captured_at': time.strftime('%Y-%m-%dT%H:%M:%S'),
        'module_base': '0x%X' % mb,
        'level': level,
        'local_entity': '0x%X' % local,
        'camera_and_angles': cam,
        'entity_list_rva': '0x%X' % RVA_ENTITY_LIST,
        'obj_size': OBJ,
        'field_offsets': {
            'm_ModelName': '0x30', 'm_iSignifierName': '0x478', 'm_scriptName': '0x590',
            'm_iHealth': '0x330', 'm_iTeamNum': '0x340',
            'm_localAngles': '0x390', 'm_customScriptInt': '0x15D4',
        },
        'entities': records,
    }
    with open(os.path.join(out, 'manifest.json'), 'w', encoding='utf-8') as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)

    # ---- 说明 ----
    kinds = {}
    for r in records:
        k = r['signifier'] or ('script:' + r['scriptName'] if r['scriptName'] else 'model-only')
        kinds[k] = kinds.get(k, 0) + 1
    with open(os.path.join(out, 'README.md'), 'w', encoding='utf-8') as f:
        f.write('# 离线实体快照\n\n')
        f.write('抓取时间：%s\n模块基址：0x%X\n关卡：%s\n对象大小：0x%X\n\n'
                % (manifest['captured_at'], mb, level, OBJ))
        f.write('## 目录\n\n')
        f.write('```\nmanifest.json        元信息 + 每个实体的 index/addr/sig/script/model/sha256\n'
                'entities/*.bin       实体对象原始字节（每个 0x%X）\n'
                'static/markers.json  静态刷点表（配准参照，183 个参考点）\n```\n\n' % OBJ)
        f.write('## 分类统计\n\n```\n')
        for k, v in sorted(kinds.items(), key=lambda x: -x[1]):
            f.write('%-34s %d\n' % (k, v))
        f.write('```\n\n')
        f.write('## 适用边界（结论强度）\n\n')
        f.write('- 只能对**本快照**、**0x%X 字节范围**、**4 字节对齐的 float32 三元组**下结论\n' % OBJ)
        f.write('- 不能排除父实体变换、间接指针链、块压缩/量化编码、其他类型（double/int16 定点）\n')
        f.write('- 未命中 ≠ 不存在，只能记为「证据不足」\n')
    print('\n已写 %s  实体 %d 个' % (out, len(records)))
    print('分类:', kinds)
    return 0


if __name__ == '__main__':
    sys.exit(main())
