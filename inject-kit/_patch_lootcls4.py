import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = ('                } else {\n'
       '                    if (distM > g_maxLoot) continue;\n'
       '                    /* 只画真正的物资。prop_script 是跳板/滑索/门这类交互物，\n'
       '                     * 全画出来会把画面弄得很乱（实测框全标在跳板上）。 */\n'
       '                    if (strncmp(e.Name, "prop_survival", 13) != 0) continue;\n'
       '                }')

new = ('                } else {\n'
       '                    if (distM > g_maxLoot) continue;\n'
       '                    /* 按模型路径分类，只画死亡箱（cls==1）。\n'
       '                     * 跳板/滑索/制造台/生物/场景道具全部过滤，\n'
       '                     * 否则画面全是乱框（实测之前全标在跳板上）。 */\n'
       '                    int cls2 = 0;\n'
       '                    DWORD nowL3 = GetTickCount();\n'
       '                    for (int q = 0; q < LOOT_MAX; q++) {\n'
       '                        if (g_lootId[q].valid &&\n'
       '                            g_lootId[q].inst == e.Inst &&\n'
       '                            nowL3 - g_lootId[q].tMs < 2000) {\n'
       '                            cls2 = g_lootId[q].cls;\n'
       '                            break;\n'
       '                        }\n'
       '                    }\n'
       '                    if (cls2 != 1) continue;\n'
       '                }')

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

# 名字：死亡箱统一显示
old2 = '                if (!player) {\n                    DWORD nowL2 = GetTickCount();'
if old2 in s:
    s = s.replace(old2,
                  '                if (!player) {\n'
                  '                    strncpy_s(c.name, 24, "死亡箱", _TRUNCATE);\n'
                  '                    DWORD nowL2 = GetTickCount();')

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("draw filter: loot bins only")
