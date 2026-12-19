import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

i = s.find("static VOID DumpBlk(PEPROCESS proc, U64 addr, ULONG len)\n{")
print("定义位置:", i)
print(s[i:i + 900] if i > 0 else "没找到定义")
