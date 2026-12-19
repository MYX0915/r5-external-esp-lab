import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\_cr3scan_block.c"
s = io.open(p, encoding="utf-8").read()

# 避免名字冲突：PMRANGE/PMRANGES 改成 CR3_
s = s.replace("PMRANGE", "CR3PMRANGE").replace("PMRANGES", "CR3PMRANGES")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("renamed to avoid type clash")
