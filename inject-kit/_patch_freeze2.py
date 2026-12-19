import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = """                        bool needReselect = false;
                        if (got[sBase + i * 9 + R->slotIdx] < 48) {
                            needReselect = true;
                        } else {"""

new = """                        bool needReselect = false;
                        /* 冻结判据：只有「矩阵不动」而「shm 坐标在动」才算
                         * 视锥剔除/槽位失效；shm 也不动 = 实体本来静止，不重选。 */
                        bool shmMoving = (fabsf(eX[i] - R->shmLastX) > 0.05f ||
                                          fabsf(eY[i] - R->shmLastY) > 0.05f ||
                                          fabsf(eZ[i] - R->shmLastZ) > 0.05f);
                        R->shmLastX = eX[i]; R->shmLastY = eY[i]; R->shmLastZ = eZ[i];
                        if (got[sBase + i * 9 + R->slotIdx] < 48) {
                            needReselect = true;
                        } else {"""

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

old2 = """                                if (dx * dx + dy * dy + dz * dz < 0.01f) {
                                    R->frozenTicks++;
                                } else {
                                    R->frozenTicks = 0;
                                }
                                R->lastX = bx; R->lastY = by; R->lastZ = bz;
                                /* 连续 30 轮 (~0.5s) 不动 → 视锥剔除，重选 */
                                if (R->frozenTicks >= 30) {
                                    needReselect = true;
                                }"""

new2 = """                                if (dx * dx + dy * dy + dz * dz < 0.01f) {
                                    R->frozenTicks++;
                                } else {
                                    R->frozenTicks = 0;
                                }
                                R->lastX = bx; R->lastY = by; R->lastZ = bz;
                                /* 连续 30 轮 (~0.5s) 矩阵不动 且 shm 在动 → 冻结 */
                                if (R->frozenTicks >= 30 && shmMoving) {
                                    needReselect = true;
                                }"""

assert s.count(old2) == 1, s.count(old2)
s = s.replace(old2, new2)

# RmEnt 加 shmLastX/Y/Z
old3 = """        float    lastX, lastY, lastZ;   /* 上一次该槽的平移 */
        unsigned frozenTicks;           /* 连续多少轮平移没变（约 0.5s 触发重选） */"""
new3 = """        float    lastX, lastY, lastZ;   /* 上一次该槽的平移 */
        float    shmLastX, shmLastY, shmLastZ;  /* 上一次 shm 坐标（判实体是否在动） */
        unsigned frozenTicks;           /* 连续多少轮平移没变（约 0.5s 触发重选） */"""
assert s.count(old3) == 1, s.count(old3)
s = s.replace(old3, new3)

# 初始化
old4 = """                        rm[k].lastX = rm[k].lastY = rm[k].lastZ = 0.0f;
                        rm[k].frozenTicks = 0;"""
new4 = """                        rm[k].lastX = rm[k].lastY = rm[k].lastZ = 0.0f;
                        rm[k].shmLastX = rm[k].shmLastY = rm[k].shmLastZ = 0.0f;
                        rm[k].frozenTicks = 0;"""
assert s.count(old4) == 1, s.count(old4)
s = s.replace(old4, new4)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("freeze criterion: only when shm is moving")
