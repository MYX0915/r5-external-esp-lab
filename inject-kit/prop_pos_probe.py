#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
prop_pos_probe.py -- 用驱动 rdm 命令抓取实体内存块，离线找世界坐标三元组

驱动协议（本机 gen35 实测可用形态）：
    sc_req.tmp --move--> sc_req.txt         下发命令
    sc_rd.bin   <-驱动--   'RD01' + n + [u32 len][len bytes] * n
命令：rdm 1 0x<addr> <len>
"""
import os, struct, sys, time

RD   = r'C:\ProgramData\sc_rd.bin'
REQ  = r'C:\ProgramData\sc_req.txt'
TMP  = r'C:\ProgramData\sc_req.tmp'
ACK  = r'C:\ProgramData\sc_ack.txt'


def _mtime(p):
    try:
        return os.path.getmtime(p)
    except OSError:
        return 0.0


def send(cmd, tries=30):
    """把命令交给常驻驱动，成功返回 True"""
    for _ in range(tries):
        try:
            with open(TMP, 'w') as f:
                f.write(cmd if cmd.endswith('\n') else cmd + '\r\n')
            os.replace(TMP, REQ)
            return True
        except OSError:
            time.sleep(0.15)
    return False


def read_rd():
    """解析 sc_rd.bin，返回 [(len, bytes), ...]"""
    try:
        with open(RD, 'rb') as f:
            blob = f.read()
    except OSError:
        return None
    if len(blob) < 8 or blob[:4] != b'RD01':
        return None
    n = struct.unpack_from('<I', blob, 4)[0]
    out, p = [], 8
    for _ in range(n):
        if p + 4 > len(blob):
            break
        ln = struct.unpack_from('<I', blob, p)[0]
        p += 4
        if p + ln > len(blob):
            break
        out.append(blob[p:p + ln])
        p += ln
    return out


def rdm(addr, size, tries=12):
    """读一段内存；返回 bytes 或 None"""
    cmd = 'rdm 1 0x%X %d' % (addr, size)
    for _ in range(tries):
        t0 = _mtime(RD)
        if not send(cmd):
            time.sleep(0.2)
            continue
        # 等驱动回写（其它客户端也会写这个文件，所以用长度+内容双重判定）
        for _ in range(40):
            time.sleep(0.06)
            if _mtime(RD) == t0:
                continue
            segs = read_rd()
            if segs and len(segs) == 1 and len(segs[0]) == size:
                return segs[0]
        # 被别的请求覆盖 -> 等一会儿重试
        time.sleep(0.25)
    return None


def f32(b, i):
    return struct.unpack_from('<f', b, i)[0]


def scan_triples(blob, minabs=300.0):
    """扫所有 4 字节对齐位置的三元组，返回 [(off, (x,y,z))]"""
    hits = []
    for o in range(0, len(blob) - 12, 4):
        x, y, z = f32(blob, o), f32(blob, o + 4), f32(blob, o + 8)
        for v in (x, y, z):
            if v != v or abs(v) > 60000.0:
                break
        else:
            if abs(x) >= minabs and abs(z) < 3000.0:
                hits.append((o, (x, y, z)))
    return hits


if __name__ == '__main__':
    tasks = [
        ('local', 0x2904C0F0, 0x2000),
        ('propA', 0x1A0809CE0, 0x2000),
        ('propB', 0x1A080B2F0, 0x2000),
    ]
    os.makedirs('blobs', exist_ok=True)
    for name, addr, size in tasks:
        data = rdm(addr, size)
        if data is None:
            print('%-6s 0x%X  读取失败（通道被占用，多试几轮）' % (name, addr))
            continue
        path = os.path.join('blobs', '%s_%X.bin' % (name, addr))
        with open(path, 'wb') as f:
            f.write(data)
        print('%-6s 0x%X  ok  %d bytes -> %s' % (name, addr, len(data), path))
