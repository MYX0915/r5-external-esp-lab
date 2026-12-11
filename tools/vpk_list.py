#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
vpk_list.py -- 列出/解出 Source2 VPK（R5Flowstate 的 server_*.bsp.pak000 系列）

目录文件格式（v2）：
    u32 magic 0x55AA1234
    u32 version
    u32 tree_size
    u32 file_data_size
    u32 archive_md5_size
    u32 other_md5_size
    u32 signature_size
    tree:
        str path\0 str ext\0 str name\0
          u32 crc, u16 preload, u16 archive, u32 offset, u32 length, u16 0xFFFF
          [preload bytes]
        ... 直到 path == ""

用法
    python tools/vpk_list.py <dir.vpk>                  # 列内容
    python tools/vpk_list.py <dir.vpk> --ext .bsp       # 只看某扩展名
    python tools/vpk_list.py <dir.vpk> --extract out/   # 解到目录
"""
import struct, sys, os, argparse


def read_cstr(b, p):
    e = b.index(b'\0', p)
    return b[p:e].decode('utf-8', 'replace'), e + 1


def parse(dir_vpk):
    b = open(dir_vpk, 'rb').read()
    magic, ver, tree_size, fd_size, md5a, md5b, sig = struct.unpack_from('<7I', b, 0)
    if magic != 0x55AA1234:
        raise SystemExit('不是 VPK（magic=0x%08X）' % magic)
    end = 28 + tree_size
    p = 28
    out = []
    source2 = (ver >> 16) >= 3          # 0x00030002 => Source2：目录里没有单独的扩展名字段
    if source2:
        while p < end:
            path, p = read_cstr(b, p)
            if path == '':
                break
            while True:
                name, p = read_cstr(b, p)
                if name == '':
                    break
                crc, preload, archive, off, ln = struct.unpack_from('<IHHII', b, p)
                p += 16
                term = struct.unpack_from('<H', b, p)[0]
                p += 2
                if term != 0xFFFF:
                    raise SystemExit('目录项终止符异常 @0x%X (term=0x%04X)' % (p, term))
                pre = b[p:p + preload]
                p += preload
                ext = name.rsplit('.', 1)[1] if '.' in name else ''
                out.append({'path': path, 'ext': ext, 'name': name,
                            'size': preload + ln, 'archive': archive,
                            'offset': off, 'length': ln, 'preload': pre,
                            'full': path + name})
        return {'magic': magic, 'version': ver, 'entries': out, 'data_size': fd_size, 'vpk': 'src2'}

    cur_path = ''
    while p < end:
        path, p = read_cstr(b, p)
        if path == '':
            break
        while True:
            ext, p = read_cstr(b, p)
            if ext == '':
                break
            name, p = read_cstr(b, p)
            crc, preload, archive, off, ln = struct.unpack_from('<IHHII', b, p)
            p += 16
            term = struct.unpack_from('<H', b, p)[0]
            p += 2
            if term != 0xFFFF:
                raise SystemExit('目录项终止符异常 @0x%X' % p)
            pre = b[p:p + preload]
            p += preload
            out.append({
                'path': path, 'ext': ext, 'name': name,
                'size': preload + ln, 'archive': archive,
                'offset': off, 'length': ln, 'preload': pre,
                'full': '%s%s.%s' % (path, name, ext),
            })
    return {'magic': magic, 'version': ver, 'entries': out, 'data_size': fd_size}


def extract(info, dir_vpk, dest, only_ext=None):
    base = dir_vpk[:-len('_dir.vpk')] if dir_vpk.endswith('_dir.vpk') else dir_vpk
    os.makedirs(dest, exist_ok=True)
    n = 0
    for e in info['entries']:
        if only_ext and ('.' + e['ext']) != only_ext:
            continue
        out = os.path.join(dest, e['full'].replace('\\', '/'))
        os.makedirs(os.path.dirname(out) or dest, exist_ok=True)
        data = e['preload']
        if e['length']:
            if e['archive'] == 0x7FFF:
                raise SystemExit('内嵌数据段未实现')
            pak = '%s%03d.vpk' % (base, e['archive'])
            with open(pak, 'rb') as f:
                f.seek(e['offset'])
                data += f.read(e['length'])
        with open(out, 'wb') as f:
            f.write(data)
        n += 1
    return n


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('vpk')
    ap.add_argument('--ext', default=None, help='只看/只解这个扩展名，如 .bsp')
    ap.add_argument('--extract', default=None, help='解包到目录')
    a = ap.parse_args()

    info = parse(a.vpk)
    print('%s  v0x%X  条目 %d' % (a.vpk, info['version'], len(info['entries'])))
    rows = info['entries']
    if a.ext:
        rows = [e for e in rows if '.' + e['ext'] == a.ext]
        print('过滤 %s 后 %d 条' % (a.ext, len(rows)))
    for e in rows[:40]:
        print('  %-52s %10d  arch=%d off=0x%X' % (e['full'], e['size'], e['archive'], e['offset']))
    if len(rows) > 40:
        print('  ... 共 %d 条' % len(rows))
    if a.extract:
        n = extract(info, a.vpk, a.extract, a.ext)
        print('已解出 %d 个文件到 %s' % (n, a.extract))
