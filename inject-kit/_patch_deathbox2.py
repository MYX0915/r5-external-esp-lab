import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# ---------- 1) 收集阶段：把 hp<=0 的 player 类实体也收进来 ----------
old = """                if (e2.Kind != 1) continue;
                /* 不限定 prop_survival：死亡箱是 prop_dynamic，
                 * 统一靠模型路径分类。 */
                lootInst[nl++] = e2.Inst;"""
new = """                /* kind=1：地图道具，靠模型路径分类。
                 * kind=0 且 hp<=0：疑似玩家死亡箱（保留 player 类名、血量 0、
                 * 模型 pilot_medium_empty）。 */
                if (e2.Kind != 1 && !(e2.Kind == 0 && e2.Hp <= 0)) continue;
                lootInst[nl++] = e2.Inst;"""
assert s.count(old) == 1
s = s.replace(old, new)

# ---------- 2) 分类规则 ----------
old2 = """    if (strstr(p, "deathbox") || strstr(p, "death_box") ||
        strstr(p, "loot_bin_death")) return 5;"""
new2 = """    if (strstr(p, "deathbox") || strstr(p, "death_box") ||
        strstr(p, "loot_bin_death")) return 5;
    if (strstr(p, "pilot_medium_empty")) return 5;   /* 玩家死亡箱 */"""
assert s.count(old2) == 1
s = s.replace(old2, new2)

# ---------- 3) 绘制分支重写（不用 goto） ----------
old3 = """                int cls2 = 0;
                if (player) {
                    if (e.Hp <= 0 || distM > g_maxEnt) continue;
                    /* 同队不画（本地队伍未知时先全当敌人） */
                    if (localTeam >= 0 && e.Team == localTeam) continue;
                } else {
                    if (distM > g_maxLoot) continue;"""
new3 = """                int  cls2 = 0;
                bool deathbox = false;
                if (player) {
                    if (e.Hp <= 0) {
                        /* hp<=0 的 player 类：只有模型是死亡箱才画 */
                        DWORD nowD = GetTickCount();
                        for (int q = 0; q < LOOT_MAX; q++) {
                            if (g_lootId[q].valid &&
                                g_lootId[q].inst == e.Inst &&
                                nowD - g_lootId[q].tMs < 2000) {
                                cls2 = g_lootId[q].cls;
                                break;
                            }
                        }
                        if (cls2 != 5) continue;
                        if (distM > g_maxLoot) continue;
                        deathbox = true;
                    } else {
                        if (distM > g_maxEnt) continue;
                        /* 同队不画（本地队伍未知时先全当敌人） */
                        if (localTeam >= 0 && e.Team == localTeam) continue;
                    }
                } else {
                    if (distM > g_maxLoot) continue;"""
assert s.count(old3) == 1, s.count(old3)
s = s.replace(old3, new3)

# ---------- 4) 名字与 enemy 标记 ----------
s = s.replace("                c.enemy = player;",
              "                c.enemy = player && !deathbox;")
s = s.replace("                if (!player) {", "                if (!player || deathbox) {")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("deathbox wired cleanly")
