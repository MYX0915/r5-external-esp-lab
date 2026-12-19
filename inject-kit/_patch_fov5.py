import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 修掉多出来的一个右括号
bad = """                }
                }
            }
        }

        int base = 0;"""
good = """                }
            }
        }

        int base = 0;"""
assert s.count(bad) == 1
s = s.replace(bad, good)

# 2) 主批次里加 tanH 读
old_add = """            /* 候选骨骼数组（每轮最多 4 份） */
            int base = nop;"""
new_add = """            /* 实时 FOV：每轮读一次（8 字节，成本可忽略） */
            int tanIdx = -1;
            if (g_viewObj) {
                tanIdx = nop;
                addrs[nop] = g_viewObj + 0xD0;
                lens[nop] = 8;
                outs[nop] = tanBuf;
                nop++;
            }

            /* 候选骨骼数组（每轮最多 4 份） */
            int base = nop;"""
assert s.count(old_add) == 1
s = s.replace(old_add, new_add)

# 3) 解析处每轮更新
old_parse = "        int b0 = doScan ? 1 : 0;"
new_parse = """        if (tanIdx >= 0 && got[tanIdx] >= 8) {
            float tv;
            memcpy(&tv, tanBuf, 4);
            if (tv > 0.05f && tv < 8.0f) {
                LONG bits;
                memcpy(&bits, &tv, 4);
                g_tanHRaw = bits;
                g_tanHTick = (LONG)GetTickCount();
            }
        }

        int b0 = doScan ? 1 : 0;"""
assert s.count(old_parse) == 1
s = s.replace(old_parse, new_parse)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("per-tick tanH wired")
