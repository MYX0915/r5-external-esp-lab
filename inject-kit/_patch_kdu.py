import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()
blk = io.open(r"E:\Users\MYX\Desktop\test-game\inject-kit\_kdu_block_full.txt",
              encoding="utf-8").read()

# 1) 替换整个渲染矩阵段（从「指针刷新」注释到 eyaw 之前）
start = s.find("        /* 指针刷新（每 10 tick 一次）与 4 个矩阵槽都塞进同一批次，")
if start < 0:
    start = s.find("        {\n            int pBase = nop;")
end = s.find("        float eyaw[BONE_MAXPLAYER];")
assert 0 < start < end, (start, end)
s = s[:start] + blk + s[end:]

# 2) RmEnt 结构换成 KDU 式：inst / ptr / slotIdx / anchor
old_struct = """    struct RmSlot {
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
        unsigned lastTick;   /* 最后一次见到该实体的 tick，用于回收 */
    };"""
new_struct = """    struct RmEnt {
        unsigned long long inst;
        unsigned long long ptr;
        int      slotIdx;    /* 已定型的槽（-1 = 还没定） */
        float    anchor;     /* 模型根 -> 脚底的 z 偏移 */
        unsigned char hasAnchor;
        unsigned lastTick;   /* 最后一次见到的 tick，用于回收 */
    };"""
assert s.count(old_struct) == 1
s = s.replace(old_struct, new_struct)

# 3) 候选槽表 + 每实体 9 个候选缓冲
s = s.replace("""    static const unsigned kSlotOff[4] = { 0xA0, 0x5F0, 0x820, 0x870 };""",
              """    /* KDU 的候选槽：0x140/0x190/0x1E0/0x230/0x320/0x370/0x3C0，
     * 加上我们实测对假人有效的 0x5F0、对玩家有效的 0xA0、以及 0x820。 */
    static const unsigned kCand[9] = { 0xA0, 0x140, 0x190, 0x1E0, 0x230,
                                       0x320, 0x370, 0x3C0, 0x5F0 };
    static BYTE pickBuf[BONE_MAXPLAYER][9][48];""")

# 4) 分配新实体时初始化新字段
s = s.replace("""                            rm[k].inst = eInst[i];
                            rm[k].ptr = 0;
                            rm[k].chosen = -1;
                            rm[k].lastTick = (unsigned)tick;
                            for (int sl = 0; sl < 4; sl++) {
                                rm[k].slot[sl].cnt = 0;
                                rm[k].slot[sl].px = 0;
                                rm[k].slot[sl].py = 0;
                                rm[k].slot[sl].pz = 0;
                                rm[k].slot[sl].anchor = 0;
                                rm[k].slot[sl].hasAnchor = 0;
                            }""",
              """                            rm[k].inst = eInst[i];
                            rm[k].ptr = 0;
                            rm[k].slotIdx = -1;
                            rm[k].anchor = 0;
                            rm[k].hasAnchor = 0;
                            rm[k].lastTick = (unsigned)tick;""")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("KDU-style single-slot path installed")
