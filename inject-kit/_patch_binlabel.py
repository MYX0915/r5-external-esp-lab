import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 分类细化：物资箱(1) / 死亡箱(5)
old = """static int ClassifyModelPath(const char* p)
{
    if (!p || !p[0]) return 0;
    if (strstr(p, "loot_bin"))           return 1;   /* 死亡箱 */
    if (strstr(p, "crafting_replicator")) return 2;  /* 制造台 */
    if (strstr(p, "prop_survival") ||
        strstr(p, "/loot_") || strstr(p, "survival/")) return 3;
    return 4;                                        /* 其它 */
}"""
new = """static int ClassifyModelPath(const char* p)
{
    if (!p || !p[0]) return 0;
    /* 死亡箱的模型名带 deathbox，先判断，避免被 loot_bin 规则吃掉 */
    if (strstr(p, "deathbox") || strstr(p, "death_box") ||
        strstr(p, "loot_bin_death")) return 5;
    if (strstr(p, "loot_bin"))           return 1;   /* 物资箱（SUPPLIES 箱） */
    if (strstr(p, "crafting_replicator")) return 2;  /* 制造台 */
    if (strstr(p, "prop_survival") ||
        strstr(p, "/loot_") || strstr(p, "survival/")) return 3;
    return 4;                                        /* 其它 */
}"""
assert s.count(old) == 1
s = s.replace(old, new)

# 2) 绘制过滤：允许 1（物资箱）和 5（死亡箱）
s = s.replace("                    if (cls2 != 1) continue;",
              "                    if (cls2 != 1 && cls2 != 5) continue;")

# 3) 名字按类别走
s = s.replace('                    strncpy_s(c.name, 24, "死亡箱", _TRUNCATE);',
              '                    strncpy_s(c.name, 24, (cls2 == 5) ? "死亡箱" : "物资箱",\n                              _TRUNCATE);')

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("labels: 物资箱 / 死亡箱 split")
