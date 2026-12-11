#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
verify_rva_refs.py -- 用 .text 里的 RIP 相对引用次数，判定哪一份偏移表匹配本机安装的 r5apex_dx12.exe

原理：对 .text 中每个 4 字节位置 i 的 disp，可能的 RIP 相对目标为
      target = text_rva + i + insn_len + disp   (insn_len ∈ {5,6,7,8})
统计有多少条指令落在给定 RVA 上。真实存在的全局变量会有一批引用，错的 RVA 通常为 0~个位数。
"""
import sys, struct, collections
import numpy as np

EXE = r'D:\R5Flowstate\Game\r5apex_dx12.exe'

TARGETS = {
    # 名字: [旧表值, 新表值]
    'EntityList':        [0x6B515D8, 0x6B53758],
    'LocalPlayer':       [0x3EAC668, 0x3EAE768],
    'localplayerHandle': [0x3D3A8D0, 0x3D3C9F0],
    'highlightSetting':  [0x72BE6C0, 0x72C0840],
    'ViewRender':        [0x5267CC0, 0x5269E40],
    'cinput':            [0x7083088, 0x7085208],
    'observerList':      [0x6B535F8, 0x6B55778],
    'NameList':          [0x95BC1A0, 0x95BE320],
}


def pe_sections(path):
    with open(path, 'rb') as f:
        data = f.read()
    if data[:2] != b'MZ':
        raise SystemExit('not PE')
    e_lfanew = struct.unpack_from('<I', data, 0x3C)[0]
    if data[e_lfanew:e_lfanew + 4] != b'PE\0\0':
        raise SystemExit('bad PE sig')
    coff = e_lfanew + 4
    nsec = struct.unpack_from('<H', data, coff + 2)[0]
    optsz = struct.unpack_from('<H', data, coff + 16)[0]
    opt = coff + 20
    magic = struct.unpack_from('<H', data, opt)[0]
    size_of_image = struct.unpack_from('<I', data, opt + 56)[0]
    sec = opt + optsz
    out = []
    for i in range(nsec):
        o = sec + i * 40
        name = data[o:o + 8].rstrip(b'\0').decode('ascii', 'replace')
        vsize, vaddr, rawsize, rawptr = struct.unpack_from('<IIII', data, o + 8)
        out.append((name, vaddr, vsize, rawptr, rawsize))
    return data, out, size_of_image


def main():
    data, secs, soi = pe_sections(EXE)
    print('镜像大小 0x%X，段数 %d' % (soi, len(secs)))
    text = [s for s in secs if s[0] == '.text']
    if not text:
        raise SystemExit('没有 .text')
    name, tva, tvsize, traw, trawsize = text[0]
    print('.text rva=0x%X vsize=0x%X raw=0x%X/0x%X' % (tva, tvsize, traw, trawsize))
    buf = data[traw:traw + min(tvsize, trawsize)]
    n = len(buf) // 4
    disp = np.frombuffer(buf[:n * 4], dtype='<i4').astype(np.int64)
    idx = np.arange(n, dtype=np.int64)

    print('\n%-20s %-12s %-12s' % ('名字', '旧 RVA 命中', '新 RVA 命中'))
    results = {}
    for key, (old_rva, new_rva) in TARGETS.items():
        cnt_old = cnt_new = 0
        for k in (5, 6, 7, 8):
            tgt = disp + idx + k + tva
            cnt_old += int(np.count_nonzero(tgt == old_rva))
            cnt_new += int(np.count_nonzero(tgt == new_rva))
        results[key] = (cnt_old, cnt_new)
        flag = '  <== 新表匹配' if cnt_new > cnt_old else ('  <== 旧表匹配' if cnt_old > cnt_new else '')
        print('%-20s %-12d %-12d%s' % (key, cnt_old, cnt_new, flag))

    ok_new = sum(1 for o, nn in results.values() if nn > o)
    ok_old = sum(1 for o, nn in results.values() if o > nn)
    print('\n判定：新表 %d 项占优，旧表 %d 项占优' % (ok_new, ok_old))


if __name__ == '__main__':
    main()
