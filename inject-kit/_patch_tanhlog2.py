import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 全局记录当前生效的 tanH
anchor = "static volatile LONG g_tanHTick = 0;  /* 写入时刻 */"
assert s.count(anchor) == 1
s = s.replace(anchor, anchor + "\nstatic volatile float g_tanHEff = 0.0f;  /* 本轮实际用于投影的值 */")

# 2) 投影处写回
old2 = """        const float fovRad = (tanH > 0.0f)
                                 ? (2.0f * atanf(tanH))
                                 : (g_fovH * 3.14159265f / 180.0f);"""
new2 = """        g_tanHEff = tanH;   /* 0 表示正在用固定 FOV */
        const float fovRad = (tanH > 0.0f)
                                 ? (2.0f * atanf(tanH))
                                 : (g_fovH * 3.14159265f / 180.0f);"""
assert s.count(old2) == 1
s = s.replace(old2, new2)

# 3) 日志加 tanH
old3 = 'ang=(%.1f,%.1f) sw=%d sh=%d",'
new3 = 'ang=(%.1f,%.1f) sw=%d sh=%d tanH=%.4f",'
assert s.count(old3) == 1
s = s.replace(old3, new3)

i = s.find('Log("diag ok=')
j = s.find(');', i)
seg = s[i:j]
k = seg.rfind('\n')
new_seg = seg[:k] + ',\n                (float)g_tanHEff' + seg[k:]
s = s[:i] + new_seg + s[j:]

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("tanH logged")
