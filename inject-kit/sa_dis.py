"""sa_dis.py -- 反汇编指定 RVA 附近（按 .text dump 的布局：file_off = RVA - 0x1000）

用法: python sa_dis.py <hexRVA> [<count>]
"""
import sys

import capstone

TEXT = r"E:\Users\MYX\Desktop\test-game\inject-kit\analysis\text_1000.bin"
RVA0 = 0x1000


def main():
    rva = int(sys.argv[1], 16)
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 40
    text = open(TEXT, "rb").read()
    p = rva - RVA0
    md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
    md.detail = False
    cnt = 0
    for ins in md.disasm(text[p:p + 0x400], rva):
        print("0x%X  %-8s %s" % (ins.address, ins.mnemonic, ins.op_str))
        cnt += 1
        if cnt >= n:
            break


if __name__ == "__main__":
    main()
