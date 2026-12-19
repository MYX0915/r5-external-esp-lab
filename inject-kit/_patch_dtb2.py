import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()
block = io.open(r"E:\Users\MYX\Desktop\test-game\inject-kit\_dtbcheck2_block.c",
                encoding="utf-8").read()

# 1) 替换旧 DtbCheck 实现（定义在 line ~2737）
i = s.find("static VOID DtbCheck(PEPROCESS proc, U64 va)\n{")
assert i > 0, i
j = s.find("\n}\n", i)
assert j > i
end = j + 3
s = s[:i] + block + s[end:]

# 2) 命令分发：支持可选毫秒参数
old = '''                            if (va) DtbCheck(proc, va);
                            else K("[mdump] dtbcheck: usage dtbcheck <hexva>\\n");'''
new = '''                            {
                                ULONG ms = 5000;
                                while (qp < le && *qp == ' ') qp++;
                                if (qp < le) {
                                    ULONG v2 = 0;
                                    while (qp < le && *qp >= '0' && *qp <= '9') {
                                        v2 = v2 * 10 + (ULONG)(*qp - '0');
                                        qp++;
                                    }
                                    if (v2 >= 200 && v2 <= 60000) ms = v2;
                                }
                                if (va) DtbCheckRun(proc, va, ms);
                                else K("[mdump] dtbcheck: usage dtbcheck <hexva> [ms]\\n");
                            }'''
assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("dtbcheck2 installed")
