import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = """            int sBase = nop;
            for (int i = 0; i < ne; i++) {
                RmEnt* R = map[i];
                unsigned long long p2 = R ? R->ptr : 0;
                bool okp = (p2 > 0x10000ULL && p2 < 0x0000800000000000ULL);
                for (int sl = 0; sl < 9; sl++) {
                    bool want = okp && (R->slotIdx < 0 || sl == R->slotIdx);
                    if (want) {
                        addrs[nop] = p2 + kCand[sl];
                        lens[nop] = 48;
                    } else {
                        addrs[nop] = eInst[i];
                        lens[nop] = 0;          /* 空操作，仅为索引对齐 */
                    }
                    outs[nop] = pickBuf[i][sl];
                    nop++;
                }
            }"""

new = """            int sBase = nop;
            static int slotReq[256][9];   /* 实体 i 的槽 sl 对应的请求下标，-1=未请求 */
            for (int i = 0; i < 256; i++)
                for (int j = 0; j < 9; j++) slotReq[i][j] = -1;
            for (int i = 0; i < ne; i++) {
                RmEnt* R = map[i];
                unsigned long long p2 = R ? R->ptr : 0;
                bool okp = (p2 > 0x10000ULL && p2 < 0x0000800000000000ULL);
                for (int sl = 0; sl < 9; sl++) {
                    bool want = okp && (R->slotIdx < 0 || sl == R->slotIdx);
                    if (!want) continue;
                    /* 只发真实要读的槽；不往请求里塞 len=0 的空操作
                     * （驱动的 MultiRead 遇到 len==0 会 break，后面整批丢）。 */
                    slotReq[i][sl] = nop;
                    addrs[nop] = p2 + kCand[sl];
                    lens[nop] = 48;
                    outs[nop] = pickBuf[i][sl];
                    nop++;
                }
            }
            int slotEnd = nop;   /* 槽位请求区结束下标（不要用 sBase + i*9 了） */"""

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

# 把 got[sBase + i * 9 + sl] 的取法改为 slotReq
s = s.replace("got[sBase + i * 9 + sl]", "(slotReq[i][sl] >= 0 ? got[slotReq[i][sl]] : 0u)")
s = s.replace("pickBuf[i][sl]", "pickBuf[i][sl]")   # 不变

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("slot requests: no more zero-length placeholders")
