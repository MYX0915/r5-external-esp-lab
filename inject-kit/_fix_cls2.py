import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# cls2 提到外层作用域
old = "                if (player) {"
assert s.count(old) == 1
s = s.replace(old, "                int cls2 = 0;\n                if (player) {")

s = s.replace("                    int cls2 = 0;\n                    DWORD nowL3",
              "                    DWORD nowL3")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("cls2 hoisted")
