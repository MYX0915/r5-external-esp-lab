import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = """                g_lootId[slot].inst = lootInst[k3];
                g_lootId[slot].id = lootBuf[k3];
                g_lootId[slot].tMs = nowL;
                g_lootId[slot].valid = 1;"""

new = """                g_lootId[slot].inst = lootInst[k3];
                g_lootId[slot].id = lootBuf[k3];
                g_lootId[slot].tMs = nowL;
                g_lootId[slot].valid = 1;

                /* 模型分类：缓存命中直接用；新指针同步读一次路径 */
                g_lootId[slot].cls = 0;
                if (modelIdx >= 0 && got[modelIdx + k3] >= 8) {
                    unsigned long long mp = modelPtrBuf[k3];
                    if (mp > 0x10000ULL && mp < 0x0000800000000000ULL) {
                        int need = 0;
                        int c = ModelClassOf(mp, &need);
                        if (c == 0 && need) {
                            char path[96];
                            RtlZeroMemory(path, sizeof(path));
                            unsigned long long a4[1] = { mp };
                            unsigned l4[1] = { 95 };
                            BYTE* o4[1] = { (BYTE*)path };
                            unsigned g4[1] = { 0 };
                            if (DrvBatch(a4, l4, 1, o4, g4) && g4[0] > 0) {
                                path[g4[0] < 95 ? g4[0] : 95] = 0;
                                for (int z3 = 0; z3 < 95 && path[z3]; z3++)
                                    if (path[z3] < 32 || path[z3] > 126)
                                        path[z3] = 0;
                                c = ClassifyModelPath(path);
                                ModelClassAdd(mp, c);
                            }
                        }
                        g_lootId[slot].cls = c;
                    }
                }"""

assert s.count(old) == 1
s = s.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("model classification wired into parse")
