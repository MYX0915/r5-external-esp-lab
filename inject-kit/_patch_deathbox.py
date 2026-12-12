import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 收集阶段：额外收集「kind=0 且 hp<=0」的实体（死亡箱候选）
old = """                if (e2.Kind != 1) continue;
                /* 不限定 prop_survival：死亡箱是 prop_dynamic，
                 * 统一靠模型路径分类。 */
                lootInst[nl++] = e2.Inst;"""
new = """                /* kind=1：地图道具（物资箱等），靠模型路径分类。
                 * kind=0 且 hp<=0：疑似玩家死亡箱——Apex 的死亡箱保留 player
                 * 类名、血量为 0，模型是 pilot_medium_empty。 */
                if (e2.Kind != 1 && !(e2.Kind == 0 && e2.Hp <= 0)) continue;
                lootInst[nl++] = e2.Inst;"""
assert s.count(old) == 1
s = s.replace(old, new)

# 2) 分类：pilot_medium_empty -> 死亡箱
old2 = """    if (strstr(p, "deathbox") || strstr(p, "death_box") ||
        strstr(p, "loot_bin_death")) return 5;"""
new2 = """    if (strstr(p, "deathbox") || strstr(p, "death_box") ||
        strstr(p, "loot_bin_death")) return 5;
    /* 空玩家模型 = 玩家死亡箱（实测 signifier 仍是 player、hp=0） */
    if (strstr(p, "pilot_medium_empty")) return 5;"""
assert s.count(old2) == 1
s = s.replace(old2, new2)

# 3) 绘制：player 分支允许 hp<=0 的死亡箱通过
old3 = """                if (player) {
                    if (e.Hp <= 0 || distM > g_maxEnt) continue;"""
new3 = """                if (player) {
                    /* hp<=0 的 player 类实体可能是死亡箱，先放行到下面按模型判定 */
                    if (e.Hp <= 0) {
                        int clsD = 0;
                        DWORD nowD = GetTickCount();
                        for (int q = 0; q < LOOT_MAX; q++) {
                            if (g_lootId[q].valid && g_lootId[q].inst == e.Inst &&
                                nowD - g_lootId[q].tMs < 2000) {
                                clsD = g_lootId[q].cls;
                                break;
                            }
                        }
                        if (clsD != 5) continue;
                        if (distM > g_maxLoot) continue;
                        /* 走下面统一的绘制流程，名字在末尾改成「死亡箱」 */
                        cls2 = 5;
                    } else if (distM > g_maxEnt) {
                        continue;
                    }
                    if (cls2 == 5) goto draw_entity;"""
assert s.count(old3) == 1
s = s.replace(old3, new3)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("deathbox candidates wired (draft)")
