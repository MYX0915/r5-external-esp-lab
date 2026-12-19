import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

# 把 dtbcheck 的完整实现在 739 行处删掉，移到 MemReadPhys/TargetDtb 之后
i = s.find("/* ================= dtbcheck")
assert i > 0
j = s.find("static VOID DtbCheck(PEPROCESS proc, U64 va);")
# 实际块从 i 到 PaTest 定义前的那个原型声明之前
block_end = s.find("static VOID PaTest(PEPROCESS proc, U64 va);", i)
assert block_end > i
block = s[i:block_end]
s = s[:i] + s[block_end:]

# 插到 TargetDtb 定义之后（找 TargetDtb 函数的结束）
td = s.find("static U64 TargetDtb(PEPROCESS proc)")
te = s.find("\n}", td)
assert te > td
ins = te + 2
s = s[:ins] + "\n" + block + s[ins:]

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("dtbcheck relocated after TargetDtb")
