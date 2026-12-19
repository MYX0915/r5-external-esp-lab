import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 在我的块里补回 pend 数组的读取 + 唯一的 DrvBatch 调用
old = "            if (nop > 0 && DrvBatch(addrs, lens, nop, outs, got)) {"
new = """            /* 候选骨骼数组（每轮最多 4 份） */
            int base = nop;
            for (int k2 = 0; k2 < pendN; k2++) {
                addrs[nop] = pendArr[k2];
                lens[nop] = BONE_STEPS * BONE_NB;
                outs[nop] = arrBuf[k2];
                nop++;
            }

            if (!DrvBatch(addrs, lens, nop, outs, got)) { Sleep(20); continue; }
            {"""
assert s.count(old) == 1
s = s.replace(old, new)

# 2) 补回 b0（yaw/shield 的起始索引）
old2 = "        float eyaw[BONE_MAXPLAYER];"
assert s.count(old2) == 1
s = s.replace(old2, "        int b0 = doScan ? 1 : 0;\n        float eyaw[BONE_MAXPLAYER];")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("batch assembly restored")
