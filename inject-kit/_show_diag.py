import io
import re

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

i = s.find('Log("diag ok=')
print(s[max(0, i - 300): i + 200])
