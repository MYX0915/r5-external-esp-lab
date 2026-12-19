import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

j = s.find('PrefixIs(p, le, "dumpblk")')
print("handler pos:", j)
print(s[j:j + 600])

# 看命令分发处的上下文（哪些命令走 request 文件）
k = s.find('PrefixIs(p, le, "rdm")')
print("\nrdm handler pos:", k)
print(s[k - 200:k + 300])
