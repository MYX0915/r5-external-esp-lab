import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 收集物资实体：不再限定 prop_survival
old = ('                if (e2.Kind != 1) continue;\n'
       '                if (strncmp(e2.Name, "prop_survival", 13) != 0) continue;\n'
       '                lootInst[nl++] = e2.Inst;')
new = ('                if (e2.Kind != 1) continue;\n'
       '                /* 不限定 prop_survival：死亡箱是 prop_dynamic，\n'
       '                 * 统一靠模型路径分类。 */\n'
       '                lootInst[nl++] = e2.Inst;')
assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

# 2) 批次里追加模型指针读取（8 字节/个）
old_batch = """            /* 物资 id：每轮读一次（4 字节/个，最多 96 个） */
            if (nl > 0) {
                lootIdx = nop;
                for (int k3 = 0; k3 < nl; k3++) {
                    addrs[nop] = lootInst[k3] + 0x15D4;
                    lens[nop] = 4;
                    outs[nop] = (BYTE*)&lootBuf[k3];
                    nop++;
                }
            }"""
new_batch = """            /* 物资：每轮读 id(4B) 与模型指针(8B) */
            if (nl > 0) {
                lootIdx = nop;
                for (int k3 = 0; k3 < nl; k3++) {
                    addrs[nop] = lootInst[k3] + 0x15D4;
                    lens[nop] = 4;
                    outs[nop] = (BYTE*)&lootBuf[k3];
                    nop++;
                }
                modelIdx = nop;
                for (int k3 = 0; k3 < nl; k3++) {
                    addrs[nop] = lootInst[k3] + 0x30;
                    lens[nop] = 8;
                    outs[nop] = (BYTE*)&modelPtrBuf[k3];
                    nop++;
                }
            }"""
assert s.count(old_batch) == 1
s = s.replace(old_batch, new_batch)

# 3) 声明 modelIdx 与缓冲
s = s.replace("        int base = 0;\n        int tanIdx = -1;\n        int lootIdx = -1;",
              "        int base = 0;\n        int tanIdx = -1;\n        int lootIdx = -1;\n        int modelIdx = -1;")
s = s.replace("    static int   lootBuf[LOOT_MAX];",
              "    static int   lootBuf[LOOT_MAX];\n    static unsigned long long modelPtrBuf[LOOT_MAX];")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("batch extended with model pointers")
