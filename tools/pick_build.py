#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
pick_build.py -- 运行时判定本机 r5apex 构建对应哪一份偏移表，并给出驱动的 RVA 建议

游戏起来后跑：
    python tools/pick_build.py 0x7FF6xxxxxxxxxx

做法：分别用旧/新表的 EntityList RVA 读 8 字节，看哪个是合法堆指针；
再用 highlightSetting RVA 验证一次（该处应指向高亮样式表）。
结果写 C:\\ProgramData\\build_pick.txt
"""
import ctypes, struct, sys, os, time

REQ = r'C:\ProgramData\sc_req.txt'
TMP = r'C:\ProgramData\sc_req.tmp'
RD  = r'C:\ProgramData\sc_rd.bin'

OLD = {'EntityList': 0x6B515D8, 'LocalPlayer': 0x3EAC668, 'localplayerHandle': 0x3D3A8D0,
       'highlightSetting': 0x72BE6C0}
NEW = {'EntityList': 0x6B53758, 'LocalPlayer': 0x3EAE768, 'localplayerHandle': 0x3D3C9F0,
       'highlightSetting': 0x72C0840}


def send(cmd, tries=10):
    for _ in range(tries):
        try:
            with open(TMP, 'w') as f:
                f.write(cmd + '\r\n')
            os.replace(TMP, REQ)
            return True
        except OSError:
            time.sleep(0.15)
    return False


def mtime(p):
    try:
        return os.path.getmtime(p)
    except OSError:
        return 0.0


def read8(addr):
    t0 = mtime(RD)
    if not send('rdm 1 0x%X 8' % addr):
        return None
    for _ in range(40):
        time.sleep(0.06)
        if mtime(RD) == t0:
            continue
        try:
            with open(RD, 'rb') as f:
                b = f.read()
        except OSError:
            continue
        if len(b) >= 16 and b[:4] == b'RD01':
            n = struct.unpack_from('<I', b, 4)[0]
            ln = struct.unpack_from('<I', b, 8)[0]
            if n >= 1 and ln == 8 and len(b) >= 20:
                return struct.unpack_from('<Q', b, 12)[0]
    return None


def plausible(v):
    return v is not None and 0x10000 <= v < 0x00007FFFFFFF0000 and (v & 0x7) == 0


def main():
    if len(sys.argv) < 2:
        print('用法: python tools/pick_build.py 0x<模块基址>')
        return 1
    mb = int(sys.argv[1], 16)
    print('模块基址 0x%X' % mb)

    score = {'old': 0, 'new': 0}
    detail = []
    for key in OLD:
        vo = read8(mb + OLD[key])
        vn = read8(mb + NEW[key])
        ok_o, ok_n = plausible(vo), plausible(vn)
        score['old'] += ok_o
        score['new'] += ok_n
        detail.append('%-18s old=0x%-14X %s   new=0x%-14X %s'
                      % (key, vo if vo is not None else 0, 'OK ' if ok_o else '-- ',
                         vn if vn is not None else 0, 'OK ' if ok_n else '--'))
        print(detail[-1])

    pick = 'new(26772072)' if score['new'] > score['old'] else (
        'old(latest)' if score['old'] > score['new'] else '无法判定')
    lines = ['模块基址 0x%X' % mb, ''] + detail + [
        '', '判定: %s   (old=%d / new=%d)' % (pick, score['old'], score['new']), '']
    if pick.startswith('new'):
        lines += ['驱动建议:',
                  '  #define RVA_ENTITY_ARRAY     0x6B53758ULL',
                  '  #define RVA_HIGHLIGHT_GLOBAL 0x72C0840ULL',
                  '  #define RVA_LOCAL_HANDLE     0x3D3FDF0ULL',
                  '  // RVA_VT_PLAYER / RVA_VT_NPC_DUMMIE 需重新推导']
    else:
        lines += ['驱动建议: 维持旧值（0x6B515D8 / 0x72BE6C0 / 0x3D3DCD0）']
    out = '\n'.join(lines)
    open(r'C:\ProgramData\build_pick.txt', 'w', encoding='utf-8').write(out)
    print('\n' + out)
    return 0


if __name__ == '__main__':
    sys.exit(main())
