import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

bad = 'CreateFileA("C:\\ProgramData\\kmaplog.txt"'
good = 'CreateFileA("C:\\\\ProgramData\\\\kmaplog.txt"'
print("found:", s.count(bad))
s = s.replace(bad, good)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("path fixed")
