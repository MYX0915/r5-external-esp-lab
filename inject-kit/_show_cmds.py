import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

for k in ("scanptr", "xref", "scanmat", "scan32"):
    key = 'PrefixIs(p, le, "%s")' % k
    i = s.find(key)
    print("===", k, "===")
    if i > 0:
        print(s[i:i + 420])
    else:
        print("not found")
