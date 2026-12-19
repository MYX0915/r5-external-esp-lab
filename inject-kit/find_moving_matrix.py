"""find_moving_matrix.py -- 找一具「渲染矩阵在变」的敌人

对每个 player/npc 实体，扫 9 个候选槽（0xA0 0x140 0x190 0x1E0 0x230
0x320 0x370 0x3C0 0x5F0），比较两次采样的平移是否变化，输出变化最大的槽。
"""

import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

LOG = r"C:\ProgramData\kmaplog.txt"
SLOTS = [0xA0, 0x140, 0x190, 0x1E0, 0x230, 0x320, 0x370, 0x3C0, 0x5F0]


def arr_and_local():
    arr = local = 0
    for l in reversed(open(LOG, encoding="utf-8", errors="replace").read().splitlines()):
        if "arr=0x" in l and not arr:
            arr = int(l.split("arr=0x")[1].split()[0], 16)
        if "local=0x" in l and not local:
            v = int(l.split("local=0x")[1].split()[0], 16)
            if v:
                local = v
        if arr and local:
            break
    return arr, local


def cstr(q, n=16):
    s = read_batch([(q, n)], timeout=0.3, tries=1)[0]
    if not s:
        return ""
    return s.split(b"\0")[0].decode("latin1", "replace")


def entities():
    arr, local = arr_and_local()
    out = []
    for base in range(0, 65536 * 0x20, 0x10000):
        buf = read_batch([(arr + base, 0x10000)], timeout=1.0, tries=1)[0]
        if not buf:
            continue
        for off in range(0, len(buf) - 0x20, 0x20):
            q = struct.unpack_from("<Q", buf, off)[0]
            if not (0x10000 < q < 0x7FFFFFFFFFFF) or (q & 7) or q == local:
                continue
            sp = read_batch([(q + 0x478, 8)], timeout=0.2, tries=1)[0]
            if not sp:
                continue
            sm = struct.unpack("<Q", sp)[0]
            if not (0x10000 < sm < 0x7FFFFFFFFFFF):
                continue
            nm = cstr(sm, 16)
            if nm.startswith("player") or nm.startswith("npc_"):
                out.append((q, nm))
    return out, local


def ptr_of(ent):
    b = read_batch([(ent + 0xF88, 8)], timeout=0.4, tries=1)[0]
    if not b:
        return 0
    p = struct.unpack("<Q", b)[0]
    return p if 0x10000 < p < 0x7FFFFFFFFFFF else 0


def mat_pos(p, slot):
    m = read_batch([(p + slot, 48)], timeout=0.4, tries=1)[0]
    if not m:
        return None
    f = struct.unpack("<12f", m)
    return (f[3], f[7], f[11])


def main():
    ents, local = entities()
    print("候选实体 %d 个 (local=0x%X)" % (len(ents), local))
    ptrs = {q: ptr_of(q) for q, _ in ents}
    for slot in SLOTS:
        for e, nm in ents:
            p = ptrs[e]
            if not p:
                continue
            a = mat_pos(p, slot)
            if not a:
                continue
            time.sleep(0.12)
            b = mat_pos(p, slot)
            if not b:
                continue
            d = sum(abs(x - y) for x, y in zip(a, b))
            if d > 0.5:
                print("ent 0x%X %-12s slot=0x%X VA=0x%X 变化=%.1f  (%.0f,%.0f,%.0f)" %
                      (e, nm, slot, p + slot, d, b[0], b[1], b[2]))


if __name__ == "__main__":
    main()
