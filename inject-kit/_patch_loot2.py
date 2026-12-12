import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 物品 id -> 显示名（先覆盖已知/常见 id，未知显示「物资#id」）
anchor = "static int             g_lootNext = 0;"
assert s.count(anchor) == 1
s = s.replace(anchor, anchor + """

/* 物品 id -> 显示名。id 来自实体 +0x15D4（SurvivalLootId）。
 * 目前只有少量 id 有据可查，其余先显示「物资#id」，
 * 在靶场/对局里逐个核对后再补全。 */
static const char* LootName(int id)
{
    switch (id) {
    case 98: case 99: case 100: case 101: case 102: case 103:
        return "R-301";
    case 137: case 141: case 226:
        return "P2020";
    case 187: return "弹药";
    case 242: return "护盾电池";
    case 254: return "护甲(Lv3)";
    case 270: return "物资#270";
    default:  return nullptr;
    }
}""")

# 2) DataThread 绘制前：kind==1 查 id
old = """                memcpy(c.name, e.Name, 24);
                c.name[23] = 0;"""
new = """                memcpy(c.name, e.Name, 24);
                c.name[23] = 0;
                /* 物资：把 id 查出来换成可读名字（id 从实体 +0x15D4 读） */
                if (!player) {
                    DWORD nowL2 = GetTickCount();
                    for (int q = 0; q < LOOT_MAX; q++) {
                        if (g_lootId[q].valid && g_lootId[q].inst == e.Inst &&
                            nowL2 - g_lootId[q].tMs < 2000) {
                            int lid = g_lootId[q].id;
                            c.hp = lid;
                            const char* nm2 = LootName(lid);
                            if (nm2) {
                                strncpy_s(c.name, 24, nm2, _TRUNCATE);
                            } else if (lid > 0) {
                                sprintf_s(c.name, 24, "物资#%d", lid);
                            }
                            break;
                        }
                    }
                }"""
assert s.count(old) == 1
s = s.replace(old, new)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("loot naming wired")
