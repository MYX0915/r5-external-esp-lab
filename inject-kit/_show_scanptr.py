import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

i = s.find("static VOID ScanPtr(PEPROCESS proc, U64 target)\n{")
print("def pos:", i)
if i > 0:
    print(s[i:i + 1400])
else:
    # 找实现体
    i2 = s.find("static VOID ScanPtr(PEPROCESS proc, U64 target)")
    j = s.find("{", i2)
    print(s[j:j + 1200])
