import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 统计每轮分类结果
anchor = "static int      g_modelClsN = 0;"
assert s.count(anchor) == 1
s = s.replace(anchor, anchor + "\nstatic volatile LONG g_lootCls1 = 0;  /* 上一轮分类为死亡箱的个数 */\nstatic volatile LONG g_lootGathered = 0; /* 上一轮收集到的 prop 实体数 */")

old = "            g_lootN = nl;"
assert s.count(old) == 1
s = s.replace(old, """            g_lootN = nl;
            g_lootGathered = nl;
            {
                LONG c1 = 0;
                for (int q = 0; q < LOOT_MAX; q++)
                    if (g_lootId[q].valid && g_lootId[q].cls == 1) c1++;
                g_lootCls1 = c1;
            }""")

# 2) 日志里输出
old2 = 'ang=(%.1f,%.1f) sw=%d sh=%d tanH=%.4f",'
new2 = 'ang=(%.1f,%.1f) sw=%d sh=%d tanH=%.4f loot=%ld/%ld",'
assert s.count(old2) == 1
s = s.replace(old2, new2)

old3 = "snap.Ang[0], snap.Ang[1], sw, sh, (float)g_tanHEff);"
assert s.count(old3) == 1
s = s.replace(old3, "snap.Ang[0], snap.Ang[1], sw, sh, (float)g_tanHEff,\n                (long)g_lootCls1, (long)g_lootGathered);")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("loot classify diagnostics added")
