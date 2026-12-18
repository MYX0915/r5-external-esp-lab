import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

i = s.find("/* ================= dtbcheck")
assert i > 0

# 块结束 = 这次块里 'RESULT: A == B' 所在函数结束后的那个大括号
k = s.find("RESULT: A == B", i)
assert k > i
m = s.find("\n}\n", k)
assert m > k
block = s[i:m + 3]
s = s[:i] + s[m + 3:]

# 插到 TargetDtb 定义之后
td = s.find("static U64 TargetDtb(PEPROCESS proc)")
assert td > 0
te = s.find("\n}", td)
assert te > td
ins = te + 2
s = s[:ins] + "\n" + block + s[ins:]

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("moved, block len", len(block))
