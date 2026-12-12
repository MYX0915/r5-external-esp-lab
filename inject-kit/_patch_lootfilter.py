import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = """                } else {
                    if (distM > g_maxLoot) continue;
                }"""

new = """                } else {
                    if (distM > g_maxLoot) continue;
                    /* 只画真正的物资。prop_script 是跳板/滑索/门这类交互物，
                     * 全画出来会把画面弄得很乱（实测框全标在跳板上）。 */
                    if (strncmp(e.Name, "prop_survival", 13) != 0) continue;
                }"""

assert s.count(old) == 1
s = s.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("filter: only prop_survival drawn")
