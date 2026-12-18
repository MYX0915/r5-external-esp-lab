import io
import re

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

for m in re.finditer(r"static VOID DtbCheck\(PEPROCESS proc, U64 va\)", s):
    print("occurrence at line", s.count("\n", 0, m.start()) + 1,
          "->", repr(s[m.start():m.start() + 60]))

i = s.find('PrefixIs(p, le, "dtbcheck")')
print("handler line", s.count("\n", 0, i) + 1 if i > 0 else None)
if i > 0:
    print(s[i - 30:i + 700])
