import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = ('                    strncpy_s(c.name, 24, (cls2 == 5) ? "\u6b7b\u4ea1\u7bb1" : "\u7269\u8d44\u7bb1",\n'
       '                              _TRUNCATE);')
new = ('                    sprintf_s(c.name, 24, "%s",\n'
       '                              (cls2 == 5) ? "\u6b7b\u4ea1\u7bb1" : "\u7269\u8d44\u7bb1");')

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("fixed string copy")
