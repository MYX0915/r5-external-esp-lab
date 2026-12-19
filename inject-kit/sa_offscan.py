"""sa_offscan.py -- 用 .pdata 函数边界做合法反汇编，再找引用某个结构偏移的指令

用法: python sa_offscan.py <off_hex> [<off_hex> ...]   (e.g. F88 1958 43C)

原理：
  .pdata 每项 (BeginAddress, EndAddress) 给出一段函数体的合法范围。
  从 BeginAddress 开始线性反汇编到 EndAddress，不会跑飞。
  然后匹配操作数里带目标位移的指令（如 [rbx + 0xF88]）。
"""
import struct
import sys

import capstone

TEXT = r"E:\Users\MYX\Desktop\test-game\inject-kit\analysis\text_1000.bin"
RVA0 = 0x1000

md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
md.detail = False


def load_pdata(path):
    raw = open(path, "rb").read()
    n = len(raw) // 12
    out = []
    for i in range(n):
        s, e, _ = struct.unpack_from("<III", raw, i * 12)
        if e > s:
            out.append((s, e))
    return out


def scan_func_set(text, off, funcs, want=40):
    offx = {off}
    hits = []
    for s, e in funcs:
        o0 = s - RVA0
        o1 = e - RVA0
        if o0 < 0 or o1 > len(text) or o1 <= o0:
            continue
        pos = o0
        while pos < o1:
            ins = next(md.disasm(text[pos:o1], pos), None)
            if ins is None:
                break
            if ("0x%X" % off) in ins.op_str or ("0x%x" % off) in ins.op_str:
                hits.append((RVA0 + ins.address, ins.mnemonic, ins.op_str))
                if len(hits) >= want:
                    return hits
            pos += ins.size
    return hits


def main():
    offs = [int(a, 16) for a in sys.argv[1:]] or [0xF88]
    text = open(TEXT, "rb").read()
    pdata = load_pdata(r"E:\Users\MYX\Desktop\test-game\inject-kit\analysis\pdata.bin")
    print("text %d bytes, %d functions" % (len(text), len(pdata)))
    for off in offs:
        hits = scan_func_set(text, off, pdata)
        print("\n=== +0x%X : %d 处引用（前 40） ===" % (off, len(hits)))
        for rva, mn, ops in hits[:40]:
            print("  RVA 0x%X  %-8s %s" % (rva, mn, ops))


if __name__ == "__main__":
    main()
