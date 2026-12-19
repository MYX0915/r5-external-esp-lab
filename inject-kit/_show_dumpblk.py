import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

i = s.find('PrefixIs(p, le, "dumpblk")')
print(s[i - 50:i + 800] if i > 0 else "not found")
