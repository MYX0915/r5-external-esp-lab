import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

# 找 dumpblk 输出写在哪
i = s.find("static VOID DumpBlk(PEPROCESS proc, U64 addr, ULONG len)\n{")
print("=== DumpBlk 尾部 ===")
j = s.find("WriteFileAt", i)
print(s[j - 300:j + 300])
