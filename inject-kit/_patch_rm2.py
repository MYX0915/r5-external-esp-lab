import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

start = s.find("            for (int i = 0; i < ne; i++) {\n                if (!map[i]) continue;")
end = s.find("        float eyaw[BONE_MAXPLAYER];")
assert 0 < start < end

new = """            for (int i = 0; i < ne; i++) {
                RmEnt* R = map[i];
                if (!R) continue;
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

                    float dx3 = x - R->slot[sl].px;
                    float dy3 = y - R->slot[sl].py;
                    float dz3 = z - R->slot[sl].pz;
                    if (dx3*dx3 + dy3*dy3 + dz3*dz3 > 0.01f) {
                        R->slot[sl].cnt++;
                        R->slot[sl].px = x;
                        R->slot[sl].py = y;
                        R->slot[sl].pz = z;
                    }
                }
            }
            if (decay) {
                for (int i = 0; i < ne; i++) {
                    RmEnt* R = map[i];
                    if (!R) continue;
                    for (int sl = 0; sl < 4; sl++) R->slot[sl].cnt /= 2;
                }
            }
            for (int i = 0; i < ne; i++) {
                RmEnt* R = map[i];
                if (!R) continue;

                /* 槽位黏性：选定后一直用，只在失效（从未读到该槽）时重选。
                 * 不再每帧拿 shm 比距离——shm 只有 1~4Hz，实体跑起来会误判。 */
                int best = R->chosen;
                if (best >= 0 && got[sBase + i * 4 + best] < 48) best = -1;
                if (best < 0) {
                    float bestD = 1e9f;
                    for (int sl = 0; sl < 4; sl++) {
                        if (got[sBase + i * 4 + sl] < 48) continue;
                        float ddx = R->slot[sl].px - eX[i];
                        float ddy = R->slot[sl].py - eY[i];
                        float d2 = ddx * ddx + ddy * ddy;
                        if (d2 < bestD) { bestD = d2; best = sl; }
                    }
                    if (best >= 0 && bestD > 1500.0f * 1500.0f) best = -1;
                    R->chosen = best;
                }
                if (best < 0) { InterlockedIncrement(&g_rmMiss); continue; }

                /* 锚点：按「实体 × 槽」各自校准（不同槽原点高度差 40~50 单位） */
                float dzA = eZ[i] - R->slot[best].pz;
                if (fabsf(dzA) < 200.0f) {
                    if (R->slot[best].hasAnchor)
                        R->slot[best].anchor = R->slot[best].anchor * 0.9f +
                                               dzA * 0.1f;
                    else {
                        R->slot[best].anchor = dzA;
                        R->slot[best].hasAnchor = 1;
                    }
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
                g_arenaPos[slot].x = R->slot[best].px;
                g_arenaPos[slot].y = R->slot[best].py;
                g_arenaPos[slot].z = R->slot[best].pz +
                                     (R->slot[best].hasAnchor
                                          ? R->slot[best].anchor : 0.0f);
                g_arenaPos[slot].tMs = nowR;
                g_arenaPos[slot].valid = 1;
                ReleaseSRWLockExclusive(&g_arenaLock);
                InterlockedIncrement(&g_arenaHits);
                InterlockedIncrement(&g_rmOk);
            }
        }

"""
s = s[:start] + new + s[end:]

# 指针缓存也改成按 Inst：用 RmEnt::ptr
s = s.replace("""                if (ptrCache[i] > 0x10000ULL &&
                    ptrCache[i] < 0x0000800000000000ULL) {
                    addrs[nop] = ptrCache[i] + kSlotOff[sl];""",
              """                unsigned long long p2 = map[i] ? map[i]->ptr : 0;
                if (p2 > 0x10000ULL && p2 < 0x0000800000000000ULL) {
                    addrs[nop] = p2 + kSlotOff[sl];""")

s = s.replace("""                    ptrCache[i] = (q > 0x10000ULL &&
                                   q < 0x0000800000000000ULL) ? q : 0;""",
              """                    unsigned long long q2 = (q > 0x10000ULL &&
                                             q < 0x0000800000000000ULL) ? q : 0;
                    if (map[i]) map[i]->ptr = q2;""")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("inst-keyed state fully wired")
