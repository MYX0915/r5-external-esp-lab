import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = """    if (!g_map) {
        for (unsigned long g = 60; g >= 30; g--) {
            wchar_t nm[64];
            swprintf_s(nm, L"Global\\\\mdump_shm_v%lu", g);
            HANDLE h = OpenFileMappingW(FILE_MAP_READ, FALSE, nm);
            if (!h) continue;
            unsigned long* cv2 = (unsigned long*)MapViewOfFile(h, FILE_MAP_READ,
                                                               0, 0, 0x1000);
            if (!cv2) { CloseHandle(h); continue; }
            unsigned long m0 = cv2[1];          /* header: Seq(0), Magic(4) */
            unsigned long s0 = cv2[0];
            bool good = (m0 == SHM_MAGIC_);
            if (good) {
                Sleep(30);
                good = (cv2[0] != s0) || true;  /* Seq 不强制要求前进（可能没实体） */
            }
            if (good) {
                g_map = h;
                g_shmGen = g;
                /* 后面统一再 MapViewOfFile 一次，这里只记录句柄与代号 */
                Log("shm: fallback attached v%lu", g);
                break;
            }
            UnmapViewOfFile(cv2);
            CloseHandle(h);
        }
    }"""

new = """    /* current 可能指向一个「代号高但不是 feed 中」的实例（实测：gen=92 的
     * mdump_hot 把 current 抢走了，而它的段我们无权打开）→ overlay 就拿着
     * 旧副本，框不动。所以真正的判据是「这个段的 Seq 还在涨」。
     * 遍历 v30..v120：打开 -> 看 Seq 在 30ms 内有没有变 -> 选在涨的那个。 */
    if (!g_map) {
        unsigned long bestGen = 0;
        unsigned long bestDelta = 0;
        HANDLE bestH = nullptr;
        for (unsigned long g = 120; g >= 30; g--) {
            wchar_t nm[64];
            swprintf_s(nm, L"Global\\\\mdump_shm_v%lu", g);
            HANDLE h = OpenFileMappingW(FILE_MAP_READ, FALSE, nm);
            if (!h) continue;
            unsigned long* cv2 = (unsigned long*)MapViewOfFile(h, FILE_MAP_READ,
                                                               0, 0, 0x1000);
            if (!cv2) { CloseHandle(h); continue; }
            unsigned long m0 = cv2[1];          /* header: Seq(0), Magic(4) */
            unsigned long s0 = cv2[0];
            bool good = (m0 == SHM_MAGIC_);
            if (good) {
                Sleep(30);
                unsigned long d = cv2[0] - s0;
                if (d > 0 && (d > bestDelta)) {
                    if (bestH) CloseHandle(bestH);
                    bestH = h;
                    bestGen = g;
                    bestDelta = d;
                } else {
                    UnmapViewOfFile(cv2);
                    CloseHandle(h);
                }
                continue;
            }
            UnmapViewOfFile(cv2);
            CloseHandle(h);
        }
        if (bestH) {
            g_map = bestH;
            g_shmGen = bestGen;
            Log("shm: live segment v%lu (seq+=%lu)", bestGen, bestDelta);
        }
    }"""

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("shm selection: pick the LIVE segment (seq advancing)")
