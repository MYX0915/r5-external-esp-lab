"""sa_offscan_fast.py -- 找引用结构偏移的指令（disp8 / disp32 都覆盖）

x86-64 里小偏移用 1 字节（disp8），大偏移用 4 字节（disp32）。
所以：
  - 目标 < 0x80  -> 搜 1 字节 disp8
  - 目标 >= 0x80 -> 搜 4 字节 disp32（注意：也可能被编码成 disp8 负数）
"""
import struct
import sys

import capstone

TEXT = r"E:\Users\MYX\Desktop\test-game\inject-kit\analysis\text_1000.bin"
RVA0 = 0x1000

md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
md.detail = False


def find_hits(text, off):
    hits = []
    seen = set()
    # disp32：4 字节小端
    pat = struct.pack("<I", off)
    start = 0
    while True:
        i = text.find(pat, start)
        if i < 0:
            break
        start = i + 1
        for back in range(1, 12):
            p = i - back
            if p < 0:
                continue
            ins = next(md.disasm(text[p:p + 20], p), None)
            if ins and ("0x%x" % off) in ins.op_str.lower():
                if ins.address not in seen:
                    seen.add(ins.address)
                    hits.append((RVA0 + ins.address, ins.mnemonic, ins.op_str))
                break
    # disp8（仅当目标 < 0x80）
    if off < 0x80:
        pat1 = bytes([off])
        start = 0
        while True:
            i = text.find(pat1, start)
            if i < 0:
                break
            start = i + 1
            for back in range(1, 10):
                p = i - back
                if p < 0:
                    continue
                ins = next(md.disasm(text[p:p + 20], p), None)
                if ins and ("0x%x" % off) in ins.op_str.lower():
                    if ins.address not in seen:
                        seen.add(ins.address)
                        hits.append((RVA0 + ins.address, ins.mnemonic, ins.op_str))
                    break
    return hits


def main():
    offs = [int(a, 16) for a in sys.argv[1:]] or [0xF88]
    text = open(TEXT, "rb").read()
    print("text", len(text))
    for off in offs:
        hits = find_hits(text, off)
        print("\n=== +0x%X : %d 处命中 ===" % (off, len(hits)))
        for rva, mn, ops in hits[:30]:
            print("  RVA 0x%X  %-8s %s" % (rva, mn, ops))


if __name__ == "__main__":
    main()
