import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 把日志路径改成可写的地方（当前用户对 ProgramData 无写权限）
old = 'fopen_s(&f, "C:\\\\ProgramData\\\\ovl_dbg.txt", "a");'
new = 'fopen_s(&f, "C:\\\\Users\\\\MYX\\\\AppData\\\\Local\\\\Temp\\\\ovl_dbg.txt", "a");'
assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("log path -> temp")
