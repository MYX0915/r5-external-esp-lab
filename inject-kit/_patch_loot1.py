import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 全局：物品 id 表（按 inst 键控）
anchor = "static volatile LONG g_rmMiss = 0;  /* 没有可用槽的次数 */"
assert s.count(anchor) == 1
s = s.replace(anchor, anchor + """
/* 物资物品 id：从实体 +0x15D4（m_customScriptInt）读到，按 Inst 键控。
 * 实测 prop_survival 上的值就是 SurvivalLootId（如 270），prop_script 恒为 0。 */
#define LOOT_MAX 96
struct LootId { unsigned long long inst; int id; DWORD tMs; int valid; };
static LootId          g_lootId[LOOT_MAX];
static volatile LONG   g_lootN = 0;      /* 已发布的条数（调试用） */
static int             g_lootNext = 0;""")

# 2) BoneThread：收集物资实体（kind==1 且名字是 prop_survival）
old_gather = """        int base = 0;
        int tanIdx = -1;"""
new_gather = """        /* 单独收集物资实体，用于读物品 id */
        unsigned long long lootInst[LOOT_MAX];
        int nl = 0;
        if (g_shm && !g_shmBad) {
            unsigned cnt2 = g_shm->Count;
            if (cnt2 > SHM_MAXENT) cnt2 = SHM_MAXENT;
            for (unsigned i2 = 0; i2 < cnt2 && nl < LOOT_MAX; i2++) {
                const SHM_ENT& e2 = g_shm->Ent[i2];
                if (e2.Kind != 1) continue;
                if (strncmp(e2.Name, "prop_survival", 13) != 0) continue;
                lootInst[nl++] = e2.Inst;
            }
        }

        int base = 0;
        int tanIdx = -1;
        int lootIdx = -1;"""
assert s.count(old_gather) == 1
s = s.replace(old_gather, new_gather)

# 3) 批次里加物品 id 读
old_batch = """            /* 实时 FOV：每轮读一次（8 字节，成本可忽略），开镜过渡也能跟上 */"""
new_batch = """            /* 物资 id：每轮读一次（4 字节/个，最多 96 个） */
            static int   lootBuf[LOOT_MAX];
            if (nl > 0) {
                lootIdx = nop;
                for (int k3 = 0; k3 < nl; k3++) {
                    addrs[nop] = lootInst[k3] + 0x15D4;
                    lens[nop] = 4;
                    outs[nop] = (BYTE*)&lootBuf[k3];
                    nop++;
                }
            }

            /* 实时 FOV：每轮读一次（8 字节，成本可忽略），开镜过渡也能跟上 */"""
assert s.count(old_batch) == 1
s = s.replace(old_batch, new_batch)

# 4) 解析：写进 g_lootId 表
old_parse = """        if (tanIdx >= 0 && got[tanIdx] >= 8) {"""
new_parse = """        if (lootIdx >= 0) {
            DWORD nowL = GetTickCount();
            for (int k3 = 0; k3 < nl && k3 < LOOT_MAX; k3++) {
                if (got[lootIdx + k3] < 4) continue;
                int slot = -1;
                for (int q = 0; q < LOOT_MAX; q++) {
                    if (g_lootId[q].valid && g_lootId[q].inst == lootInst[k3]) {
                        slot = q; break;
                    }
                }
                if (slot < 0) {
                    slot = g_lootNext;
                    g_lootNext = (g_lootNext + 1) % LOOT_MAX;
                }
                g_lootId[slot].inst = lootInst[k3];
                g_lootId[slot].id = lootBuf[k3];
                g_lootId[slot].tMs = nowL;
                g_lootId[slot].valid = 1;
            }
            g_lootN = nl;
        }

        if (tanIdx >= 0 && got[tanIdx] >= 8) {"""
assert s.count(old_parse) == 1
s = s.replace(old_parse, new_parse)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("loot id read wired")
