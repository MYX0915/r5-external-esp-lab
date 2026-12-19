import io
import re

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# ---------- 1) 删掉独立的 slot-select 块（它自己有两次 DrvBatch）----------
start_marker = "                    /* 从一个实体的 *(0xF88) 对象里选「更新最快」的世界矩阵槽。"
a = s.find(start_marker)
assert a > 0, "slot-select block not found"
# 该块以紧随其后的 addrs 声明为结束界
end_marker = "        unsigned long long addrs[1 + 2 * BONE_MAXPLAYER + 4];"
b = s.find(end_marker, a)
assert b > a
s = s[:a] + s[b:]

# ---------- 2) 新增缓冲区声明 ----------
old_decl = """    static BYTE yawBuf[BONE_MAXPLAYER][16];
    static BYTE shBuf[BONE_MAXPLAYER][8];
    int tick = 0;"""
new_decl = """    static BYTE yawBuf[BONE_MAXPLAYER][16];
    static BYTE shBuf[BONE_MAXPLAYER][8];
    /* 渲染矩阵槽：指针缓存 + 每实体 4 个候选槽 */
    static unsigned long long ptrCache[BONE_MAXPLAYER] = { 0 };
    static BYTE ptrBuf[BONE_MAXPLAYER][8];
    static BYTE slotBuf[BONE_MAXPLAYER][4][48];
    static const unsigned kSlotOff[4] = { 0xA0, 0x5F0, 0x820, 0x870 };
    int tick = 0;"""
assert s.count(old_decl) == 1
s = s.replace(old_decl, new_decl)

# ---------- 3) 批量数组容量放大 ----------
s = s.replace("        unsigned long long addrs[1 + 2 * BONE_MAXPLAYER + 4];",
              "        unsigned long long addrs[1 + 7 * BONE_MAXPLAYER + 4];")
s = s.replace("        unsigned lens[1 + 2 * BONE_MAXPLAYER + 4];",
              "        unsigned lens[1 + 7 * BONE_MAXPLAYER + 4];")
s = s.replace("        BYTE* outs[1 + 2 * BONE_MAXPLAYER + 4];",
              "        BYTE* outs[1 + 7 * BONE_MAXPLAYER + 4];")
s = s.replace("        unsigned got[1 + 2 * BONE_MAXPLAYER + 4];",
              "        unsigned got[1 + 7 * BONE_MAXPLAYER + 4];")

# ---------- 4) 把 指针刷新 + 4 个槽 加进同一个批次 ----------
old_ops = """        int base = nop;
        for (int i = 0; i < pendN; i++) {"""
new_ops = """        /* 指针刷新（每 10 tick 一次）与 4 个矩阵槽都塞进同一批次，
         * 这样一轮只有一次驱动往返，才能跑到 60Hz。 */
        int pBase = nop;
        bool refreshPtr = (ptrCache[0] == 0) || ((tick % 10) == 0);
        if (refreshPtr) {
            for (int i = 0; i < ne; i++) {
                addrs[nop] = eInst[i] + 0xF88;
                lens[nop] = 8;
                outs[nop] = ptrBuf[i];
                nop++;
            }
        }
        int sBase = nop;
        for (int i = 0; i < ne; i++) {
            for (int sl = 0; sl < 4; sl++) {
                if (ptrCache[i] > 0x10000ULL &&
                    ptrCache[i] < 0x0000800000000000ULL) {
                    addrs[nop] = ptrCache[i] + kSlotOff[sl];
                    lens[nop] = 48;
                    outs[nop] = slotBuf[i][sl];
                } else {
                    /* 还没有指针时读一个安全地址，保持索引对齐 */
                    addrs[nop] = eInst[i];
                    lens[nop] = 48;
                    outs[nop] = slotBuf[i][sl];
                }
                nop++;
            }
        }
        int base = nop;
        for (int i = 0; i < pendN; i++) {"""
assert s.count(old_ops) == 1
s = s.replace(old_ops, new_ops)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("merged batches (step 1/2)")
