"""dump_sections.py -- 用驱动的 rdm 批量读导出 r5apex 的 .text / .rdata

rdm <n> <addrHex> <lenDec>...  一次最多 128 段 / 4MB，二进制输出。
实测 1MB 单段 0.04s，比 dumpblk（每次 4KB 文本）快两个数量级。
"""
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

CHUNK = 0x100000          # 1MB 一块（低于 4MB 上限，留余量）
KLOG = r"C:\ProgramData\kmaplog.txt"
OUTDIR = r"E:\Users\MYX\Desktop\test-game\inject-kit\analysis"


def modbase():
    for line in reversed(open(KLOG, encoding="utf-8", errors="replace").read().splitlines()):
        if "mb=0x" in line:
            return int(line.split("mb=0x")[1].split()[0], 16)
    return 0


def sections(mb):
    h = read_batch([(mb, 0x2000)], timeout=1.0, tries=1)[0]
    if not h:
        return []
    e = struct.unpack_from("<I", h, 0x3C)[0]
    nsec = struct.unpack_from("<H", h, e + 6)[0]
    opt = struct.unpack_from("<H", h, e + 20)[0]
    so = 24 + opt
    out = []
    for i in range(nsec):
        o = e + so + i * 40
        nm = h[o:o + 8].rstrip(b"\0").decode("latin1", "replace")
        vs = struct.unpack_from("<I", h, o + 8)[0]
        va = struct.unpack_from("<I", h, o + 12)[0]
        out.append((nm, vs, va))
    return out


def dump(mb, nm, va, size, out_path):
    total = size & ~3
    buf = bytearray()
    off = 0
    t0 = time.time()
    while off < total:
        n = min(CHUNK, total - off) & ~3
        if n == 0:
            break
        b = read_batch([(mb + va + off, n)], timeout=4.0, tries=1)[0]
        if not b or len(b) < n:
            print("  0x%X 读取失败(%d/%d)" % (va + off, len(b) if b else 0, n))
            time.sleep(0.2)
            continue
        buf += b
        off += n
    open(out_path, "wb").write(bytes(buf))
    print("%-8s -> %s  %d 字节  %.1fs" %
          (nm, out_path, len(buf), time.time() - t0))
    return len(buf)


def main():
    mb = modbase()
    if not mb:
        print("拿不到模块基址（游戏在跑吗）")
        return
    print("模块基址 0x%X" % mb)
    secs = sections(mb)
    if not secs:
        print("读不到节表")
        return
    want = sys.argv[1:] or [".text", ".rdata"]
    for nm, vs, va in secs:
        if nm not in want:
            continue
        p = "%s\\%s_%X.bin" % (OUTDIR, nm.strip("."), va)
        print("dump %s VA=0x%X size=0x%X" % (nm, va, vs))
        dump(mb, nm, va, vs, p)


if __name__ == "__main__":
    main()
