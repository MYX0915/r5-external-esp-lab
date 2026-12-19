import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = """                            R->slotIdx = pick2;
                            R->frozenTicks = 0;
                            R->lastX = b2x; R->lastY = b2y; R->lastZ = b2z;
                            bx = b2x; by = b2y; bz = b2z;
                            InterlockedIncrement(&g_rmReselect);"""

new = """                            if (pick2 == R->slotIdx) {
                                /* 重选结果和原来同一个槽：说明不是槽位失效，
                                 * 只是实体静止/没数据，不要把 frozenTicks 清零后
                                 * 又立刻再触发（会空转）。 */
                                R->lastX = b2x; R->lastY = b2y; R->lastZ = b2z;
                                R->frozenTicks = 0;
                                bx = b2x; by = b2y; bz = b2z;
                            } else {
                                R->slotIdx = pick2;
                                R->frozenTicks = 0;
                                R->lastX = b2x; R->lastY = b2y; R->lastZ = b2z;
                                bx = b2x; by = b2y; bz = b2z;
                                InterlockedIncrement(&g_rmReselect);
                            }"""

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("reselect only counted when slot actually changes")
