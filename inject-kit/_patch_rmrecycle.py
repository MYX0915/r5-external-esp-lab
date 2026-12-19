import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) RmEnt 加 lastTick
s = s.replace("""    struct RmEnt {
        unsigned long long inst;
        unsigned long long ptr;
        RmSlot slot[4];
        int    chosen;
    };""",
              """    struct RmEnt {
        unsigned long long inst;
        unsigned long long ptr;
        RmSlot slot[4];
        int    chosen;
        unsigned lastTick;   /* 最后一次见到该实体的 tick，用于回收 */
    };""")

# 2) 分配时初始化 lastTick；查找命中时刷新
s = s.replace("""                RmEnt* e2 = nullptr;
                for (int k = 0; k < SHM_MAXENT; k++) {
                    if (rm[k].inst == eInst[i]) { e2 = &rm[k]; break; }
                }""",
              """                RmEnt* e2 = nullptr;
                for (int k = 0; k < SHM_MAXENT; k++) {
                    if (rm[k].inst == eInst[i]) {
                        e2 = &rm[k];
                        e2->lastTick = (unsigned)tick;
                        break;
                    }
                }""")

s = s.replace("""                            rm[k].inst = eInst[i];
                            rm[k].ptr = 0;
                            rm[k].chosen = -1;""",
              """                            rm[k].inst = eInst[i];
                            rm[k].ptr = 0;
                            rm[k].chosen = -1;
                            rm[k].lastTick = (unsigned)tick;""")

# 3) 定期回收：超过 400 tick（约 5 秒）没见到的实体释放
s = s.replace("""            int rmUsed = 0;
            for (int i = 0; i < BONE_MAXPLAYER; i++) map[i] = nullptr;""",
              """            int rmUsed = 0;
            /* 回收长时间没出现的实体占位：否则实体一局内不断刷新会把表占满，
             * 新实体分配不到状态 -> 拿不到渲染矩阵 -> 退回低频坐标
             * （这正是「开局正常、打一会儿越来越慢」的成因）。 */
            for (int k = 0; k < SHM_MAXENT; k++) {
                if (rm[k].inst && (unsigned)tick - rm[k].lastTick > 400)
                    rm[k].inst = 0;
            }
            for (int i = 0; i < BONE_MAXPLAYER; i++) map[i] = nullptr;""")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("rm table recycling added")
