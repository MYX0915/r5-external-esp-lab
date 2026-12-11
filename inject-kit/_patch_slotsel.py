import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = """            for (int i = 0; i < ne; i++) {
                int best = -1, bc = 0;
                for (int sl = 0; sl < 4; sl++) {
                    if (hist[i][sl].inst != eInst[i]) continue;
                    if (hist[i][sl].cnt > bc) { bc = hist[i][sl].cnt; best = sl; }
                }
                if (best < 0) continue;"""

new = """            for (int i = 0; i < ne; i++) {
                /* 选槽判据：**离 shm 坐标最近**，而不是「变化最快」。
                 * shm 的 +0x7830/+0x978 虽然只有 1~4Hz，但它是身体位置的真值；
                 * 而 0x820/0x870 这类变化更快的槽是肢体/挂点矩阵（手、头），
                 * 选到它们框就会偏、会跳——实测就是这个原因。 */
                int best = -1;
                float bestD = 1e9f;
                for (int sl = 0; sl < 4; sl++) {
                    if (hist[i][sl].inst != eInst[i]) continue;
                    float ddx = hist[i][sl].px - eX[i];
                    float ddy = hist[i][sl].py - eY[i];
                    float d2 = ddx * ddx + ddy * ddy;
                    if (d2 < bestD) { bestD = d2; best = sl; }
                }
                if (best < 0) continue;
                if (bestD > 1500.0f * 1500.0f) continue;   /* 差太远，不可信 */"""

assert s.count(old) == 1, s.count(old)
s = s.replace(old, newl if False else new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("slot selection: nearest to shm position")
