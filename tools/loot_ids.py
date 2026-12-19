#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
loot_ids.py -- Apex SurvivalLootId 处理工具

用途
  1. 解析完整 enum 头（把用户给的文本存成 refs/apex-loot-ids.hpp 后自动读）
  2. 把「同一把枪的 6 个变体」归一化成基本面 + 稀有度，避免 ESP 里 6 个名字打架
  3. 生成 C++ / JSON 查表，直接给 overlay 用
  4. 给出与 highlight 行的对应关系（我们已验证的样式行）

用法
  python tools/loot_ids.py                 # 用内置核心表 + 若存在 refs/apex-loot-ids.hpp 则全量解析
  python tools/loot_ids.py --header path   # 指定头文件
"""
import argparse, json, os, re, sys, collections

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DEFAULT_HEADER = os.path.join(ROOT, 'refs', 'apex-loot-ids.hpp')
OUT_DIR = os.path.join(ROOT, 'inject-kit', 'dist')

# ---------------------------------------------------------------- 稀有度/套装

# 后缀 -> (稀有度, 是否空投)
SUFFIX = [
    ('_whiteset',   ('white',  False)),
    ('_blueset',    ('blue',   False)),
    ('_purpleset',  ('purple', False)),
    ('_mythicset',  ('mythic', False)),
    ('_gold',       ('gold',   False)),
    ('_crate',      ('crate',  True)),
    ('_paintball_blueset',   ('blue',   False)),
    ('_paintball_purpleset', ('purple', False)),
    ('_paintball_gold',      ('gold',   False)),
    ('_paintball',           ('normal', False)),
]

# 我们已实测的高亮样式行（apply-loot-preset.ps1 / 第 171 节）
RARITY_ROW = {
    'crate':  54,   # 空投/T4
    'gold':   27,   # 金 / T5
    'purple': 60,   # 紫 / T3
    'blue':   67,   # 蓝 / T2
    'white':  79,   # 白 / T1
    'normal': 20,   # 世界武器
    'ammo':   71,
    'dummy':  80,
}

RARITY_RGB = {
    'white':  (230, 230, 230),
    'blue':   (13, 115, 255),
    'purple': (140, 38, 255),
    'gold':   (255, 204, 64),
    'crate':  (255, 13, 13),
    'mythic': (255, 80, 80),
    'normal': (255, 166, 0),
    'ammo':   (25, 230, 51),
}

# ---------------------------------------------------------------- 核心表
# 只收「ESP 必须区分」的条目：枪的 base id、弹药、消耗品、护甲、瞄具、主流配件。
# 全量请用 --header 解析（脚本自动补全）。
CORE = {
    # ---- 武器（base id；带变体的 id 用 normalize 归并到这里）
    1:  ('mp_weapon_sniper',            '克雷贝尔',        'weapon'),
    2:  ('mp_weapon_mastiff',           '敖犬',           'weapon'),
    8:  ('mp_weapon_lstar',             'L-STAR',        'weapon'),
    14: ('mp_weapon_energy_ar',         '哈沃克',          'weapon'),
    20: ('mp_weapon_esaw',              '专注',           'weapon'),
    26: ('mp_weapon_doubletake',        '三重式',          'weapon'),
    32: ('mp_weapon_vinson',            'VK-47 平行',     'weapon'),
    38: ('mp_weapon_hemlok',            '赫姆洛克',        'weapon'),
    44: ('mp_weapon_auto_hemlok',       '赫姆洛克爆破',     'weapon'),
    50: ('mp_weapon_g2',                'G7 侦察',        'weapon'),
    56: ('mp_weapon_alternator_smg',    '转换者',          'weapon'),
    62: ('mp_weapon_r97',               'R-99',          'weapon'),
    68: ('mp_weapon_pdw',               '猎兽',           'weapon'),
    74: ('mp_weapon_volt_smg',          '电能冲锋枪',       'weapon'),
    80: ('mp_weapon_dmr',               '长弓',           'weapon'),
    86: ('mp_weapon_defender',          '充能步枪',        'weapon'),
    92: ('mp_weapon_lmg',               'M600 喷火',      'weapon'),
    98: ('mp_weapon_rspn101',           'R-301',         'weapon'),
    104:('mp_weapon_shotgun',           'EVA-8',         'weapon'),
    110:('mp_weapon_energy_shotgun',    '和平捍卫者',       'weapon'),
    116:('mp_weapon_shotgun_pistol',    '莫桑比克',        'weapon'),
    131:('mp_weapon_wingman',           '辅助手枪',        'weapon'),
    137:('mp_weapon_semipistol',        'P2020',         'weapon'),
    148:('mp_weapon_autopistol',        'RE-45',         'weapon'),
    160:('mp_weapon_sentinel',          '哨兵',           'weapon'),
    166:('mp_weapon_epg',               'EPG-1',         'weapon'),
    168:('mp_weapon_bow',               '波塞克',          'weapon'),
    176:('mp_weapon_3030',              '30-30',         'weapon'),
    181:('mp_weapon_nemesis',           '复仇女神',        'weapon'),
    194:('mp_weapon_dragon_lmg',        '暴走',           'weapon'),
    200:('mp_weapon_car',               'C.A.R.',        'weapon'),
    274:('mp_weapon_throwingknife',     '投掷刀刃',        'weapon'),
    275:('mp_weapon_thermite_grenade',  '铝热剂',          'throwable'),
    276:('mp_weapon_frag_grenade',      '碎片手雷',        'throwable'),
    277:('mp_weapon_grenade_emp',       '电弧星',          'throwable'),
    # ---- 弹药
    187:('bullet',      '轻型弹药',   'ammo'),
    188:('special',     '能量弹药',   'ammo'),
    189:('shotgun',     '霰弹枪弹药', 'ammo'),
    190:('highcal',     '重型弹药',   'ammo'),
    191:('sniper',      '狙击弹药',   'ammo'),
    192:('arrows',      '箭矢',       'ammo'),
    # ---- 消耗品
    238:('health_pickup_ultimate',    '绝招加速剂',   'heal'),
    239:('health_pickup_combo_full',  '凤凰治疗包',   'heal'),
    240:('health_pickup_health_large','医疗箱',       'heal'),
    241:('health_pickup_health_small','注射器',       'heal'),
    242:('health_pickup_combo_large', '护盾电池',     'heal'),
    243:('health_pickup_combo_small', '小型护盾电池',  'heal'),
    # ---- 头盔 / 护甲 / 护盾核心 / 击倒盾 / 背包
    248:('helmet_pickup_lv4_armor_upgrade', '金头盔',   'helmet'),
    251:('armor_pickup_lv0',          '防护罩 0',     'armor'),
    252:('armor_pickup_lv1',          '防护罩 1',     'armor'),
    253:('armor_pickup_lv2',          '防护罩 2',     'armor'),
    254:('armor_pickup_lv3',          '防护罩 3',     'armor'),
    256:('armor_pickup_lv0_evolving', '进化盾 0',     'armor'),
    257:('armor_pickup_lv1_evolving', '进化盾 1',     'armor'),
    258:('armor_pickup_lv2_evolving', '进化盾 2',     'armor'),
    259:('armor_pickup_lv3_evolving', '进化盾 3',     'armor'),
    261:('armor_core_pickup_lv1',     '护盾核心 1',   'armorcore'),
    262:('armor_core_pickup_lv2',     '护盾核心 2',   'armorcore'),
    263:('armor_core_pickup_lv3',     '护盾核心 3',   'armorcore'),
    265:('incapshield_pickup_lv0',    '击倒护盾 0',   'incap'),
    266:('incapshield_pickup_lv1',    '击倒护盾 1',   'incap'),
    267:('incapshield_pickup_lv2',    '击倒护盾 2',   'incap'),
    268:('incapshield_pickup_lv3',    '击倒护盾 3',   'incap'),
    270:('backpack_pickup_lv1',       '背包 1',       'backpack'),
    271:('backpack_pickup_lv2',       '背包 2',       'backpack'),
    272:('backpack_pickup_lv3',       '背包 3',       'backpack'),
    273:('backpack_pickup_lv4_revive_boost', '金背包', 'backpack'),
    # ---- 瞄具（ESP 通常只标 3x 以上）
    278:('optic_cq_hcog_classic',      '1x 经典',      'optic'),
    279:('optic_cq_hcog_bruiser',      '2x 格斗家',    'optic'),
    282:('optic_cq_threat',            '1x 威胁',      'optic'),
    283:('optic_ranged_hcog',          '3x 游侠',      'optic'),
    284:('optic_ranged_aog_variable',  '2-4x',        'optic'),
    285:('optic_sniper',               '6x 狙击',      'optic'),
    286:('optic_sniper_variable',      '4-8x',        'optic'),
    287:('optic_sniper_threat',        '4-10x 威胁',   'optic'),
    # ---- 关键配件（ESP 里一般只留这几类）
    288:('barrel_stabilizer_l1', '枪管稳定器 1', 'attach'),
    292:('laser_sight_l1',       '激光 1',      'attach'),
    296:('bullets_mag_l1',       '轻型弹匣 1',   'attach'),
    300:('highcal_mag_l1',       '重型弹匣 1',   'attach'),
    304:('energy_mag_l1',        '能量弹匣 1',   'attach'),
    308:('sniper_mag_l1',        '狙击弹匣 1',   'attach'),
    312:('shotgun_bolt_l1',      '霰弹枪栓 1',   'attach'),
    316:('stock_tactical_l1',    '标准枪托 1',   'attach'),
    319:('stock_sniper_l1',      '狙击枪托 1',   'attach'),
}

# 变体 id 段里「不是变体、是独立武器」的特例
SPECIAL_VARIANTS = {
    44: 'mp_weapon_auto_hemlok',      # 赫姆洛克爆破（独立枪）
    122: 'mp_weapon_shotgun_pistol_crate_akimbo',
    143: 'mp_weapon_semipistol_crate_akimbo',
    150: 'mp_weapon_autopistol_fusion',   # RE-45 连发（独立枪）
    167: 'mp_weapon_epg_tethered',
    170: 'mp_weapon_bow_cupid',
}


def split_suffix(ident):
    """返回 (base_ident, rarity, is_crate)；长后缀优先，避免 _gold 抢在 _paintball_gold 前面"""
    best = None
    for suf, (rar, crate) in SUFFIX:
        if ident.endswith(suf) and (best is None or len(suf) > len(best[0])):
            best = (suf, rar, crate)
    if best:
        suf, rar, crate = best
        return ident[:-len(suf)], rar, crate
    return ident, 'normal', False


def classify(ident):
    if ident.startswith('mp_weapon_'):
        if 'grenade' in ident or 'thermite' in ident:
            return 'throwable'
        return 'weapon'
    if ident in ('bullet', 'special', 'shotgun', 'highcal', 'sniper', 'arrows',
                 'arrowsBundle'):
        return 'ammo'
    if ident.startswith('health_pickup'):
        return 'heal'
    if ident.startswith('helmet_pickup'):
        return 'helmet'
    if ident.startswith('armor_core'):
        return 'armorcore'
    if ident.startswith('armor_pickup'):
        return 'armor'
    if ident.startswith('incapshield'):
        return 'incap'
    if ident.startswith('backpack'):
        return 'backpack'
    if ident.startswith('optic_'):
        return 'optic'
    if ident.startswith(('bullets_mag', 'highcal_mag', 'energy_mag', 'sniper_mag',
                         'shotgun_bolt', 'stock_', 'barrel_', 'laser_sight')):
        return 'attach'
    if ident.startswith(('hopup_', 'dormant_hopup')):
        return 'hopup'
    if ident.startswith('augment_'):
        return 'augment'
    return 'misc'


def parse_header(path):
    """解析 enum 全量：id -> (ident, cn, kind)"""
    out = {}
    pat = re.compile(r'^\s*(\w+)\s*=\s*(\d+)\s*,?\s*(?://\s*(.*))?$')
    with open(path, encoding='utf-8', errors='replace') as f:
        for line in f:
            m = pat.match(line)
            if not m:
                continue
            ident, sid, cn = m.group(1), int(m.group(2)), (m.group(3) or '').strip()
            if ident == 'blank':
                continue
            out[sid] = (ident, cn or ident, classify(ident))
    return out


def build(table):
    rows = []
    for sid, (ident, cn, kind) in sorted(table.items()):
        base, rar, is_crate = split_suffix(ident)
        rows.append({
            'id': sid,
            'ident': ident,
            'base': base,
            'kind': kind,
            'rarity': rar,
            'is_crate': is_crate,
            'name_cn': cn,
            'row': RARITY_ROW.get('ammo' if kind == 'ammo' else rar, RARITY_ROW['normal']),
            'rgb': RARITY_RGB.get('ammo' if kind == 'ammo' else rar, RARITY_RGB['normal']),
        })
    return rows


def emit(rows, out_dir=OUT_DIR):
    os.makedirs(out_dir, exist_ok=True)
    js = os.path.join(out_dir, 'loot_ids.json')
    with open(js, 'w', encoding='utf-8') as f:
        json.dump(rows, f, ensure_ascii=False, indent=1)
    hpp = os.path.join(out_dir, 'loot_ids.h')
    rows_sorted = sorted(rows, key=lambda r: r['id'])
    with open(hpp, 'w', encoding='utf-8') as f:
        f.write('// auto-generated by tools/loot_ids.py  (build-agnostic, 由 SurvivalLootId enum 导出)\n'
                '#pragma once\n'
                '#include <cstdint>\n\n'
                'struct LootInfo {\n'
                '    std::uint16_t id;\n'
                '    const char*   ident;\n'
                '    const char*   name_cn;\n'
                '    const char*   kind;      // weapon/ammo/heal/armor/optic/attach/...\n'
                '    const char*   rarity;    // normal/white/blue/purple/gold/crate/mythic\n'
                '    int           hlRow;     // 已实测的 highlight 样式行\n'
                '    unsigned char r, g, b;\n'
                '};\n\n'
                'inline const LootInfo* LootLookup(std::uint16_t id) {\n'
                '    static const LootInfo k[] = {\n')
        for r in rows_sorted:
            f.write('        {%d, "%s", "%s", "%s", "%s", %d, %d, %d, %d},\n'
                    % (r['id'], r['ident'], r['name_cn'].replace('"', "'"),
                       r['kind'], r['rarity'], r['row'],
                       r['rgb'][0], r['rgb'][1], r['rgb'][2]))
        f.write('    };\n'
                '    // 表按 id 升序排列，二分查找\n'
                '    int lo = 0, hi = (int)(sizeof(k) / sizeof(k[0])) - 1;\n'
                '    while (lo <= hi) {\n'
                '        int mid = (lo + hi) >> 1;\n'
                '        if (k[mid].id == id) return &k[mid];\n'
                '        if (k[mid].id < id) lo = mid + 1; else hi = mid - 1;\n'
                '    }\n'
                '    return nullptr;\n'
                '}\n')
    return js, hpp


def summarize(rows):
    kinds = collections.Counter(r['kind'] for r in rows)
    rars = collections.Counter(r['rarity'] for r in rows)
    print('条目 %d 条' % len(rows))
    print('  类别: %s' % dict(kinds))
    print('  稀有度: %s' % dict(rars))
    # 变体聚合示例
    fam = collections.defaultdict(list)
    for r in rows:
        if r['kind'] == 'weapon':
            fam[r['base']].append(r['id'])
    multi = {k: v for k, v in fam.items() if len(v) > 1}
    print('  武器族 %d 个，其中 %d 个族有多个变体（最多 %d 个）'
          % (len(fam), len(multi), max((len(v) for v in multi.values()), default=1)))
    for k in list(multi)[:3]:
        print('    例: %s -> %s' % (k, multi[k]))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--header', default=DEFAULT_HEADER)
    a = ap.parse_args()

    table = dict(CORE)
    if os.path.exists(a.header):
        full = parse_header(a.header)
        # 全量覆盖核心表（核心表只用于 header 缺失时兜底）
        table = {k: v for k, v in full.items() if k in CORE}
        table.update(CORE)
        extra = len(full) - len(table)
        print('已解析 %s：%d 条，其中 %d 条同时在核心表里，核心表补 %d 条'
              % (a.header, len(full), len(full) - extra, extra))
        rows = build(full)
    else:
        print('未找到 %s，只用内置核心表（%d 条）。把 enum 存成该路径即可全量。'
              % (a.header, len(table)))
        rows = build(table)

    summarize(rows)
    js, hpp = emit(rows)
    print('\n已输出:\n  %s\n  %s' % (js, hpp))
    return 0


if __name__ == '__main__':
    sys.exit(main())
