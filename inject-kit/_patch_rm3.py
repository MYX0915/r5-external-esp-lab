import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 把 RmSlot / RmEnt / rm / map 提到 BoneThread 函数开头（批处理和解析都要用）
old_head = """    static const unsigned kSlotOff[4] = { 0xA0, 0x5F0, 0x820, 0x870 };
    int tick = 0;"""
new_head = """    static const unsigned kSlotOff[4] = { 0xA0, 0x5F0, 0x820, 0x870 };

    /* 渲染矩阵状态：全部按 Inst 键控（实体列表顺序每轮会变，按下标会错位） */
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
        int    chosen;
    };
    static RmEnt  rm[SHM_MAXENT];
    static RmEnt* map[BONE_MAXPLAYER];

    int tick = 0;"""
assert s.count(old_head) == 1
s = s.replace(old_head, new_head)

# 2) 删掉块内重复定义
old_block = """            /* 所有状态按 Inst（实体唯一 ID）键控，不按数组下标：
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
new_block = """            static DWORD decayMs = 0;"""
assert s.count(old_block) == 1
s = s.replace(old_block, new_block)

# 3) 删掉块内 map 的重复声明
s = s.replace("""            static RmEnt* map[BONE_MAXPLAYER];
            int rmUsed = 0;""", """            int rmUsed = 0;""")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("statics hoisted to function scope")
