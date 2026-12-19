import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = """                int best = -1;
                float bestD = 1e9f;
                for (int sl = 0; sl < 4; sl++) {
                    if (hist[i][sl].inst != eInst[i]) continue;
                    float ddx = hist[i][sl].px - eX[i];
                    float ddy = hist[i][sl].py - eY[i];
                    float d2 = ddx * ddx + ddy * ddy;
                    if (d2 < bestD) { bestD = d2; best = sl; }
                }
                if (best < 0) continue;
                /* 强约束：矩阵位置必须与 shm 坐标（身体真值）足够接近。
                 * 实测选错槽时框会画到地面/空地上，就是这个距离过大。 */
                if (bestD > 300.0f * 300.0f) continue;"""

new = """                /* 槽位黏性（sticky）：一旦选定就持续使用，只在失效时重选。
                 * 原因：shm 身体坐标只有 1~4Hz，实体一跑 1 秒就移动 400 单位，
                 * 用「离 shm 最近」或「距离门限」来判断会误判成不可信，
                 * 从而退回低频 shm —— 表现就是「一开始跟得上，跑起来就滞后」。 */
                static int chosen[BONE_MAXPLAYER] = { -1, -1, -1, -1, -1, -1,
                                                      -1, -1, -1, -1, -1, -1,
                                                      -1, -1, -1, -1 };
                int best = -1;
                if (chosen[i] >= 0 && hist[i][chosen[i]].inst == eInst[i]) {
                    best = chosen[i];
                } else {
                    float bestD = 1e9f;
                    for (int sl = 0; sl < 4; sl++) {
                        if (hist[i][sl].inst != eInst[i]) continue;
                        float ddx = hist[i][sl].px - eX[i];
                        float ddy = hist[i][sl].py - eY[i];
                        float d2 = ddx * ddx + ddy * ddy;
                        if (d2 < bestD) { bestD = d2; best = sl; }
                    }
                    if (best >= 0 && bestD > 1500.0f * 1500.0f) best = -1;
                    chosen[i] = best;
                }
                if (best < 0) continue;"""

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("sticky slot selection")
