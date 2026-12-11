import io
import re

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()
block = io.open(r"E:\Users\MYX\Desktop\test-game\inject-kit\_patest_block.c",
                encoding="utf-8").read()

# 1) 把 PaTest 插到 MemRead 定义之前
anchor = "static NTSTATUS MemRead(PEPROCESS proc, U64 va, PVOID dst, SIZE_T len)\n{"
assert s.count(anchor) == 1
s = s.replace(anchor, block + "\n" + anchor)

# 2) 加命令分发：放在 readonly 之前
cmd_anchor = '                        else if (PrefixIs(p, le, "findlocal")) {'
assert s.count(cmd_anchor) == 1
cmd_new = '''                        else if (PrefixIs(p, le, "pa")) {
                            const UCHAR* qp = p + 2;
                            U64 va = 0;
                            while (qp < le && *qp == ' ') qp++;
                            while (qp < le) {
                                int hi = HexNibInj(*qp);
                                if (hi < 0) break;
                                va = (va << 4) | (U64)hi;
                                qp++;
                            }
                            if (va) PaTest(proc, va);
                            else K("[mdump] pa: usage pa <hexva>\\n");
                        }
''' + cmd_anchor
s = s.replace(cmd_anchor, cmd_new)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("PaTest patched")
