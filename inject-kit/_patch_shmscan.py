import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

anchor = """    if (!g_map) g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, L"Global\\\\mdump_shmV1");"""
assert s.count(anchor) == 1, s.count(anchor)

new = """    /* current 可能被退出中的旧实例删掉（实测出现过 magic=0），
     * 所以再从高到低扫一遍 v30..v60，取「Magic 正确且 Seq 在动」的那一段。 */
    if (!g_map) {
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
                g_shm = (ShmHeader*)cv2;
                Log("shm: fallback attached v%lu", g);
                break;
            }
            UnmapViewOfFile(cv2);
            CloseHandle(h);
        }
    }

""" + anchor

s = s.replace(anchor, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("shm fallback scan added")
