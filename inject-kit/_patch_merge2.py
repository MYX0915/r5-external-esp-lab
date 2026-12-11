import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# ---------- 5) 批次返回后：先解析指针，再解析槽并发布坐标 ----------
anchor = """        int b0 = doScan ? 1 : 0;
        float eyaw[BONE_MAXPLAYER];"""
new = """        int b0 = doScan ? 1 : 0;

        /* 先更新指针缓存 */
        if (refreshPtr) {
            for (int i = 0; i < ne; i++) {
                if (got[pBase + i] >= 8) {
                    unsigned long long q;
                    memcpy(&q, ptrBuf[i], 8);
                    ptrCache[i] = (q > 0x10000ULL &&
                                   q < 0x0000800000000000ULL) ? q : 0;
                }
            }
        }

        /* 解析 4 个候选槽，按「近 1 秒变化次数」选最快的一个发布 */
        {
            static struct {
                unsigned long long inst;
                float px, py, pz;
                int   cnt;
            } hist[BONE_MAXPLAYER][4] = {};
            static float anchorZ[BONE_MAXPLAYER];
            static int   anchorInit[BONE_MAXPLAYER] = { 0 };
            static DWORD decayMs = 0;
            DWORD nowR = GetTickCount();
            bool decay = (nowR - decayMs >= 1000);
            if (decay) decayMs = nowR;

            for (int i = 0; i < ne; i++) {
                if (ptrCache[i] == 0) continue;
                for (int sl = 0; sl < 4; sl++) {
                    if (got[sBase + i * 4 + sl] < 48) continue;
                    float f[12];
                    memcpy(f, slotBuf[i][sl], 48);
                    float n0 = sqrtf(f[0]*f[0] + f[1]*f[1] + f[2]*f[2]);
                    float n1 = sqrtf(f[4]*f[4] + f[5]*f[5] + f[6]*f[6]);
                    if (n0 < 0.85f || n0 > 1.15f ||
                        n1 < 0.85f || n1 > 1.15f) continue;
                    float x = f[3], y = f[7], z = f[11];
                    if (!(x == x && y == y && z == z)) continue;
                    if (fabsf(x) > 40000.0f || fabsf(y) > 40000.0f ||
                        fabsf(z) > 8000.0f) continue;
                    if (fabsf(x) < 1.0f && fabsf(y) < 1.0f) continue;

                    if (hist[i][sl].inst != eInst[i]) {
                        hist[i][sl].inst = eInst[i];
                        hist[i][sl].px = x;
                        hist[i][sl].py = y;
                        hist[i][sl].pz = z;
                        hist[i][sl].cnt = 0;
                        if (sl == 0) { anchorInit[i] = 0; }
                        continue;
                    }
                    float dx3 = x - hist[i][sl].px;
                    float dy3 = y - hist[i][sl].py;
                    float dz3 = z - hist[i][sl].pz;
                    if (dx3*dx3 + dy3*dy3 + dz3*dz3 > 0.01f) {
                        hist[i][sl].cnt++;
                        hist[i][sl].px = x;
                        hist[i][sl].py = y;
                        hist[i][sl].pz = z;
                    }
                }
            }
            if (decay) {
                for (int i = 0; i < ne; i++)
                    for (int sl = 0; sl < 4; sl++)
                        hist[i][sl].cnt = hist[i][sl].cnt / 2;
            }
            for (int i = 0; i < ne; i++) {
                int best = -1, bc = 0;
                for (int sl = 0; sl < 4; sl++) {
                    if (hist[i][sl].inst != eInst[i]) continue;
                    if (hist[i][sl].cnt > bc) { bc = hist[i][sl].cnt; best = sl; }
                }
                if (best < 0) continue;
                /* 锚点校准：矩阵原点是模型根，用 shm 的脚底 z 校正 */
                float dzA = eZ[i] - hist[i][best].pz;
                if (fabsf(dzA) < 200.0f) {
                    if (anchorInit[i])
                        anchorZ[i] = anchorZ[i] * 0.9f + dzA * 0.1f;
                    else { anchorZ[i] = dzA; anchorInit[i] = 1; }
                }
                int slot = -1;
                for (int k = 0; k < SHM_MAXENT; k++) {
                    if (g_arenaPos[k].valid && g_arenaPos[k].inst == eInst[i]) {
                        slot = k; break;
                    }
                }
                if (slot < 0) {
                    slot = g_arenaNext;
                    g_arenaNext = (g_arenaNext + 1) % SHM_MAXENT;
                }
                AcquireSRWLockExclusive(&g_arenaLock);
                g_arenaPos[slot].inst = eInst[i];
                g_arenaPos[slot].x = hist[i][best].px;
                g_arenaPos[slot].y = hist[i][best].py;
                g_arenaPos[slot].z = hist[i][best].pz +
                                     (anchorInit[i] ? anchorZ[i] : 0.0f);
                g_arenaPos[slot].tMs = nowR;
                g_arenaPos[slot].valid = 1;
                ReleaseSRWLockExclusive(&g_arenaLock);
                InterlockedIncrement(&g_arenaHits);
            }
        }

        float eyaw[BONE_MAXPLAYER];"""
assert s.count(anchor) == 1
s = s.replace(anchor, new)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("merged batches (step 2/2)")
