import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 日志格式加 tanH
old = 'ang=(%.1f,%.1f) sw=%d sh=%d",'
new = 'ang=(%.1f,%.1f) sw=%d sh=%d tanH=%.4f",'
assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

# 2) 参数表末尾加 tanH 的值：找 diag 的 Log 调用块
i = s.find('Log("diag ok=')
j = s.find(');', i)
seg = s[i:j]
print("参数段：")
print(seg[seg.find('snap.Ok'):])

# 在最后一个实参后追加
k = seg.rfind('\n')
args_tail = seg[k:]
new_seg = seg[:k] + ',\n                (float)(tanNow)' + args_tail
print("\n新参数尾部：", args_tail)
io.open(p, "w", encoding="utf-8", newline="").write(s[:i] + new_seg + s[j:])
print("patched")
