import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 取出解析段里的映射块（含回收），整段删除
start = s.find("            int rmUsed = 0;\n            /* 回收长时间没出现的实体占位")
end = s.find("            for (int i = 0; i < ne; i++) {\n                RmEnt* R = map[i];")
assert 0 < start < end
mapping_block = s[start:end]
s = s[:start] + s[end:]

# 把它插到「采集实体之后、组批次之前」
# 定位：ne 采集结束后的 hooks 位置 —— 用 kSlotOff 前的 pBase 计算处
anchor = "        /* 指针刷新（每 10 tick 一次）与 4 个矩阵槽都塞进同一批次，"
i = s.find(anchor)
assert i > 0

# 清洗映射块里的缩进（原为解析段内 12 空格，这里用 8 空格）
lines = []
for ln in mapping_block.rstrip().splitlines():
    lines.append(ln[4:] if ln.startswith("    ") else ln)
mapping_block = "\n".join(lines) + "\n\n"

s = s[:i] + mapping_block + s[i:]

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("mapping moved before batch")
