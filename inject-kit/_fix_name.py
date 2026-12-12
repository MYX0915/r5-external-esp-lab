import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

i = s.find("sprintf_s(c.name, 24,")
assert i > 0
j = s.find(";", i)
old = s[i:j + 1]
new = ('if (cls2 == 5) memcpy(c.name, "\\xE6\\xAD\\xBB\\xE4\\xBA\\xA1\\xE7\\xAE\\xB1", 10);\n'
       '                    else            memcpy(c.name, "\\xE7\\x89\\xA9\\xE8\\xB5\\x84\\xE7\\xAE\\xB1", 10);\n'
       '                    c.name[23] = 0;')
s = s[:i] + new + s[j + 1:]
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("replaced sprintf_s with memcpy of utf8 bytes")
