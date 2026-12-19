import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()
block = io.open(r"E:\Users\MYX\Desktop\test-game\inject-kit\_cr3scan_block.c",
                encoding="utf-8").read()

# 1) 代码块插到 DtbCheckRun 之后（那之后是 DtbCheck）
anchor = "static VOID DtbCheck(PEPROCESS proc, U64 va)\n{"
i = s.find(anchor)
assert i > 0
j = s.find("\n}\n", i)
assert j > i
s = s[:j + 3] + "\n" + block + "\n" + s[j + 3:]

# 2) 原型
proto = "static VOID DtbCheck(PEPROCESS proc, U64 va);"
assert s.count(proto) >= 1
s = s.replace(proto, proto + "\nstatic void Cr3Scan(PEPROCESS proc, U64 va);", 1)

# 3) 命令入口（放在 dtbcheck 之后）
cmd_anchor = '''                        else if (PrefixIs(p, le, "findlocal")) {'''
assert s.count(cmd_anchor) == 1
new_cmd = '''                        else if (PrefixIs(p, le, "cr3scan")) {
                            const UCHAR* qp = p + 7;
                            U64 va = 0;
                            while (qp < le && *qp == ' ') qp++;
                            while (qp < le) {
                                int hi = HexNibInj(*qp);
                                if (hi < 0) break;
                                va = (va << 4) | (U64)hi;
                                qp++;
                            }
                            if (va) Cr3Scan(proc, va);
                            else K("[mdump] cr3scan: usage cr3scan <hexva>\\n");
                        }
''' + cmd_anchor
s = s.replace(cmd_anchor, new_cmd)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("cr3scan inserted")
