import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()
block = io.open(r"E:\Users\MYX\Desktop\test-game\inject-kit\_dtbcheck_block.c",
                encoding="utf-8").read()

# 1) 插入代码块（放在 PaTest 定义之后、DriverEntry 之前）
anchor = "static VOID PaTest(PEPROCESS proc, U64 va)"
i = s.find(anchor)
assert i > 0
# 找到 PaTest 函数结束（下一个顶层 static 或 DriverEntry）
j = s.find("\nstatic ", i + len(anchor))
if j < 0:
    j = s.find("NTSTATUS DriverEntry", i)
assert j > i
s = s[:j] + "\n" + block + s[j:]

# 2) 命令分发：放在 pa 分支之后
cmd_anchor = '                        else if (PrefixIs(p, le, "findlocal")) {'
assert s.count(cmd_anchor) == 1
cmd_new = '''                        else if (PrefixIs(p, le, "dtbcheck")) {
                            const UCHAR* qp = p + 8;
                            U64 va = 0;
                            while (qp < le && *qp == ' ') qp++;
                            while (qp < le) {
                                int hi = HexNibInj(*qp);
                                if (hi < 0) break;
                                va = (va << 4) | (U64)hi;
                                qp++;
                            }
                            if (va) DtbCheck(proc, va);
                            else K("[mdump] dtbcheck: usage dtbcheck <hexva>\\n");
                        }
''' + cmd_anchor
s = s.replace(cmd_anchor, cmd_new)

# 3) 原型声明（PaTest 原型附近）
proto_anchor = "static VOID PaTest(PEPROCESS proc, U64 va);"
assert s.count(proto_anchor) >= 1
s = s.replace(proto_anchor, proto_anchor + "\nstatic VOID DtbCheck(PEPROCESS proc, U64 va);", 1)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("dtbcheck inserted")
