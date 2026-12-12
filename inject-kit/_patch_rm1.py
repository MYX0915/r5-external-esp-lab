import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()
src = s

# ---------- A. 用 Inst 键控的状态表替换按下标的状态 ----------
old_state = """            /* 锚点必须按「实体 × 槽」分别记：不同槽的原点高度不同
             * （0xA0 与 0x5F0 实测差 40~50 单位），共用一份会让框跳到地面。 */
            static float anchorZ[BONE_MAXPLAYER][4];
            static int   anchorInit[BONE_MAXPLAYER][4] = { {0} };
            static DWORD decayMs = 0;"""
new_state = """            /* 所有状态按 Inst（实体唯一 ID）键控，不按数组下标：
             * 驱动的实体列表每轮顺序会变，按下标存会让状态错位并反复重置
             * （实测只有 33% 的实体能拿到渲染矩阵位置，其余退回低频 shm）。 */
            struct RmSlot {
                float px, py, pz;
                int   cnt;
                float anchor;
                unsigned char hasAnchor;
            };
            struct RmEnt {
                unsigned long long inst;
                unsigned long long ptr;
                RmSlot slot[4];
                int    chosen;      /* -1 = 未选 */
            };
            static RmEnt rm[SHM_MAXENT];
            static DWORD decayMs = 0;"""
assert s.count(old_state) == 1
s = s.replace(old_state, new_state)

# ---------- B. 实体映射到 RmEnt ----------
old_map = """            for (int i = 0; i < ne; i++) {
                if (ptrCache[i] == 0) continue;"""
new_map = """            /* 每 tick 把实体映射到稳定的 RmEnt（按 Inst 查找/分配） */
            static RmEnt* map[BONE_MAXPLAYER];
            int rmUsed = 0;
            for (int i = 0; i < BONE_MAXPLAYER; i++) map[i] = nullptr;
            for (int i = 0; i < ne; i++) {
                RmEnt* e2 = nullptr;
                for (int k = 0; k < SHM_MAXENT; k++) {
                    if (rm[k].inst == eInst[i]) { e2 = &rm[k]; break; }
                }
                if (!e2) {
                    for (int k = 0; k < SHM_MAXENT; k++) {
                        if (rm[k].inst == 0) {
                            rm[k].inst = eInst[i];
                            rm[k].ptr = 0;
                            rm[k].chosen = -1;
                            for (int sl = 0; sl < 4; sl++) {
                                rm[k].slot[sl].cnt = 0;
                                rm[k].slot[sl].px = 0;
                                rm[k].slot[sl].py = 0;
                                rm[k].slot[sl].pz = 0;
                                rm[k].slot[sl].anchor = 0;
                                rm[k].slot[sl].hasAnchor = 0;
                            }
                            e2 = &rm[k];
                            break;
                        }
                    }
                }
                map[i] = e2;
                if (e2) rmUsed++;
            }

            for (int i = 0; i < ne; i++) {
                if (!map[i]) continue;"""
assert s.count(old_map) == 1
s = s.replace(old_map, new_map)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("step A/B done")
