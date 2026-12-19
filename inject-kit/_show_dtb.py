import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

i = s.find("static U64 TargetDtb(PEPROCESS proc)")
print("=== TargetDtb ===")
print(s[i:i + 1700])

j = s.find('PrefixIs(p, le, "pa")')
print("\n=== pa handler region ===")
print(s[j - 200:j + 900])
