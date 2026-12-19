import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) RmEnt 加字段
old_field = """        unsigned char hasAnchor;
        unsigned lastTick;   /* 最后一次见到的 tick，用于回收 */
    };"""
new_field = """        unsigned char hasAnchor;
        unsigned lastTick;   /* 最后一次见到的 tick，用于回收 */
        /* 槽位健康度：检测冻结 + 重选 */
        float    lastX, lastY, lastZ;   /* 上一次该槽的平移 */
        unsigned frozenTicks;           /* 连续多少轮平移没变（约 0.5s 触发重选） */
        unsigned char slotPicked;       /* 本轮是否刚重选过 */
    };"""
assert s.count(old_field) == 1
s = s.replace(old_field, new_field)

# 2) 初始化时清零新字段（新实体分配处）
old_init = """                        rm[k].anchor = 0;
                        rm[k].hasAnchor = 0;
                        rm[k].lastTick = (unsigned)tick;"""
new_init = """                        rm[k].anchor = 0;
                        rm[k].hasAnchor = 0;
                        rm[k].lastX = rm[k].lastY = rm[k].lastZ = 0.0f;
                        rm[k].frozenTicks = 0;
                        rm[k].slotPicked = 0;
                        rm[k].lastTick = (unsigned)tick;"""
assert s.count(old_init) == 1
s = s.replace(old_init, new_init)

# 3) 定型判定：把「只看这一个槽」改成「已定型也要检测冻结 → 重选」
old_else = """                    } else {
                        /* 已定型：只看这一个槽 */
                        if (got[sBase + i * 9 + R->slotIdx] < 48) {
                            InterlockedIncrement(&g_rmMiss);
                            continue;
                        }
                        float f[12];
                        memcpy(f, pickBuf[i][R->slotIdx], 48);
                        bx = f[3]; by = f[7]; bz = f[11];
                        if (!(bx == bx && by == by && bz == bz)) continue;
                        if (fabsf(bx) > 40000.0f || fabsf(by) > 40000.0f ||
                            fabsf(bz) > 8000.0f) {
                            InterlockedIncrement(&g_rmMiss);
                            continue;
                        }
                        if (fabsf(bx) < 1.0f && fabsf(by) < 1.0f) continue;
                    }"""
new_else = """                    } else {
                        /* 已定型：只看这一个槽；但若连续多轮平移不变，
                         * 视为视锥剔除/槽位失效 → 重新扫 9 槽挑一个好槽。 */
                        bool needReselect = false;
                        if (got[sBase + i * 9 + R->slotIdx] < 48) {
                            needReselect = true;
                        } else {
                            float f[12];
                            memcpy(f, pickBuf[i][R->slotIdx], 48);
                            bx = f[3]; by = f[7]; bz = f[11];
                            if (!(bx == bx && by == by && bz == bz)) {
                                needReselect = true;
                            } else if (fabsf(bx) > 40000.0f || fabsf(by) > 40000.0f ||
                                       fabsf(bz) > 8000.0f) {
                                needReselect = true;
                            } else if (fabsf(bx) < 1.0f && fabsf(by) < 1.0f) {
                                needReselect = true;
                            } else {
                                /* 冻结检测：平移有没有变（阈值 0.01） */
                                float dx = bx - R->lastX;
                                float dy = by - R->lastY;
                                float dz = bz - R->lastZ;
                                if (dx * dx + dy * dy + dz * dz < 0.01f) {
                                    R->frozenTicks++;
                                } else {
                                    R->frozenTicks = 0;
                                }
                                R->lastX = bx; R->lastY = by; R->lastZ = bz;
                                /* 连续 30 轮 (~0.5s) 不动 → 视锥剔除，重选 */
                                if (R->frozenTicks >= 30) {
                                    needReselect = true;
                                }
                            }
                        }

                        if (needReselect) {
                            /* 候选里选：合法矩阵 + 离 shm 最近 */
                            float bestD = 1e9f;
                            int  pick2 = -1;
                            float b2x = 0, b2y = 0, b2z = 0;
                            for (int sl = 0; sl < 9; sl++) {
                                if (got[sBase + i * 9 + sl] < 48) continue;
                                float f[12];
                                memcpy(f, pickBuf[i][sl], 48);
                                float n0 = sqrtf(f[0]*f[0] + f[1]*f[1] + f[2]*f[2]);
                                float n1 = sqrtf(f[4]*f[4] + f[5]*f[5] + f[6]*f[6]);
                                if (n0 < 0.85f || n0 > 1.15f ||
                                    n1 < 0.85f || n1 > 1.15f) continue;
                                float x = f[3], y = f[7], z = f[11];
                                if (!(x == x && y == y && z == z)) continue;
                                if (fabsf(x) > 40000.0f || fabsf(y) > 40000.0f ||
                                    fabsf(z) > 8000.0f) continue;
                                if (fabsf(x) < 1.0f && fabsf(y) < 1.0f) continue;
                                float ddx = x - eX[i], ddy = y - eY[i];
                                float d2 = ddx * ddx + ddy * ddy;
                                if (d2 < bestD) { bestD = d2; pick2 = sl;
                                                  b2x = x; b2y = y; b2z = z; }
                            }
                            if (pick2 < 0 || bestD > 800.0f * 800.0f) {
                                InterlockedIncrement(&g_rmMiss);
                                continue;
                            }
                            R->slotIdx = pick2;
                            R->frozenTicks = 0;
                            R->lastX = b2x; R->lastY = b2y; R->lastZ = b2z;
                            bx = b2x; by = b2y; bz = b2z;
                            InterlockedIncrement(&g_rmReselect);
                        } else {
                            /* 仍然用当前槽的值（已在上面读出） */
                        }
                    }"""
assert s.count(old_else) == 1
s = s.replace(old_else, new_else)

# 4) 全局计数器
old_ctr = "static volatile LONG g_rmMiss = 0;  /* 没有可用槽的次数 */"
new_ctr = old_ctr + "\nstatic volatile LONG g_rmReselect = 0;  /* 槽位重选次数 */"
assert s.count(old_ctr) == 1
s = s.replace(old_ctr, new_ctr)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("slot freeze detection + reselect installed")
