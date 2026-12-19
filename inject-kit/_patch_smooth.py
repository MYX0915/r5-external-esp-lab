import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) ArenaPos 增加速度字段（用于两次采样之间外推，消除 61.7Hz -> 123fps 的抖动）
s = s.replace("""struct ArenaPos {
    unsigned long long inst;
    float x, y, z;
    DWORD tMs;
    int   valid;
};""",
              """struct ArenaPos {
    unsigned long long inst;
    float x, y, z;
    float vx, vy, vz;   /* 速度（单位/秒），用于两次采样之间外推 */
    DWORD tMs;
    int   valid;
};""")

# 2) 发布处：用「新值 - 上次值」/dt 估速度
s = s.replace("""                    AcquireSRWLockExclusive(&g_arenaLock);
                    g_arenaPos[slot].inst = eInst[i];
                    g_arenaPos[slot].x = bx;
                    g_arenaPos[slot].y = by;
                    g_arenaPos[slot].z = zOut;
                    g_arenaPos[slot].tMs = nowR;
                    g_arenaPos[slot].valid = 1;""",
              """                    /* 先取旧值与旧时刻，算出速度（用于外推） */
                    float ovx = 0, ovy = 0, ovz = 0;
                    DWORD oldT = 0;
                    {
                        AcquireSRWLockShared(&g_arenaLock);
                        if (g_arenaPos[slot].valid &&
                            g_arenaPos[slot].inst == eInst[i]) {
                            oldT = g_arenaPos[slot].tMs;
                            if (nowR > oldT) {
                                float dt = (float)(nowR - oldT) / 1000.0f;
                                if (dt > 0.004f && dt < 0.5f) {
                                    float k = 1.0f / dt;
                                    float nx = (bx - g_arenaPos[slot].x) * k;
                                    float ny = (by - g_arenaPos[slot].y) * k;
                                    float nz = (zOut - g_arenaPos[slot].z) * k;
                                    /* 限幅：避免瞬移造成速度爆炸（>1200 单位/秒 视为无效） */
                                    if (nx * nx + ny * ny < 1200.0f * 1200.0f) {
                                        ovx = nx; ovy = ny; ovz = nz;
                                    }
                                }
                            }
                        }
                        ReleaseSRWLockShared(&g_arenaLock);
                    }

                    AcquireSRWLockExclusive(&g_arenaLock);
                    g_arenaPos[slot].inst = eInst[i];
                    g_arenaPos[slot].x = bx;
                    g_arenaPos[slot].y = by;
                    g_arenaPos[slot].z = zOut;
                    g_arenaPos[slot].vx = ovx;
                    g_arenaPos[slot].vy = ovy;
                    g_arenaPos[slot].vz = ovz;
                    g_arenaPos[slot].tMs = nowR;
                    g_arenaPos[slot].valid = 1;""")

# 3) DataThread 消费处：按「距采样时刻的时间」外推，绘制帧率下平滑
s = s.replace("""                        if (g_arenaPos[s].valid &&
                            g_arenaPos[s].inst == e.Inst &&
                            nowA - g_arenaPos[s].tMs < 300) {
                            ex = g_arenaPos[s].x;
                            ey = g_arenaPos[s].y;
                            ez = g_arenaPos[s].z;
                            break;""",
              """                        if (g_arenaPos[s].valid &&
                            g_arenaPos[s].inst == e.Inst &&
                            nowA - g_arenaPos[s].tMs < 300) {
                            /* 外推：采样是 ~62Hz，绘制是 ~123fps，
                             * 不外推的话同一坐标会被画两帧再跳一下（看起来掉帧）。
                             * 外推量限制在 80ms 内，避免长间隔时冲过头。 */
                            float age = (float)(nowA - g_arenaPos[s].tMs) / 1000.0f;
                            if (age > 0.080f) age = 0.080f;
                            ex = g_arenaPos[s].x + g_arenaPos[s].vx * age;
                            ey = g_arenaPos[s].y + g_arenaPos[s].vy * age;
                            ez = g_arenaPos[s].z + g_arenaPos[s].vz * age;
                            break;""")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("velocity extrapolation added")
