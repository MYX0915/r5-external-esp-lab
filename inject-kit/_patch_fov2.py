import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 在 BoneThread 里周期刷新 tanH：
#   1) 从 kmaplog 读模块基址（驱动每 8ms 写一次 mb=0x...）
#   2) 读 *(base+0x5269E40) 拿 CViewSetup 对象
#   3) 读该对象 +0xD0 的 8 字节，取低 4 字节 = tan(FOV/2)
anchor = """        int base = 0;
        {
            int pBase = nop;"""
assert s.count(anchor) == 1

new = """        /* ---- 每 120 tick 刷新一次实时 FOV ---- */
        if ((tick % 120) == 0) {
            static unsigned long long viewObj = 0;
            static unsigned long long modBase = 0;
            if (!modBase) {
                /* 驱动把模块基址写在 kmaplog 的 feed scan 行里 */
                HANDLE hf = CreateFileA("C:\\ProgramData\\kmaplog.txt",
                                        GENERIC_READ,
                                        FILE_SHARE_READ | FILE_SHARE_WRITE,
                                        nullptr, OPEN_EXISTING,
                                        FILE_ATTRIBUTE_NORMAL, nullptr);
                if (hf != INVALID_HANDLE_VALUE) {
                    char buf[8192];
                    DWORD got2 = 0;
                    SetFilePointer(hf, -4000, nullptr, FILE_END);
                    if (ReadFile(hf, buf, sizeof(buf) - 1, &got2, nullptr) && got2) {
                        buf[got2] = 0;
                        char* p2 = buf;
                        char* lastMb = nullptr;
                        while ((p2 = strstr(p2, "mb=0x")) != nullptr) {
                            lastMb = p2 + 5;
                            p2 += 5;
                        }
                        if (lastMb) modBase = _strtoui64(lastMb, nullptr, 16);
                    }
                    CloseHandle(hf);
                }
            }
            if (modBase) {
                if (!viewObj) {
                    unsigned long long a2[1] = { modBase + 0x5269E40 };
                    unsigned l2[1] = { 8 };
                    BYTE* o2[1] = { (BYTE*)&viewObj };
                    unsigned g2[1] = { 0 };
                    if (DrvBatch(a2, l2, 1, o2, g2) && g2[0] >= 8) {
                        if (viewObj < 0x10000ULL ||
                            viewObj >= 0x0000800000000000ULL)
                            viewObj = 0;
                    }
                }
                if (viewObj) {
                    float pair[2] = { 0, 0 };
                    unsigned long long a3[1] = { viewObj + 0xD0 };
                    unsigned l3[1] = { 8 };
                    BYTE* o3[1] = { (BYTE*)pair };
                    unsigned g3[1] = { 0 };
                    if (DrvBatch(a3, l3, 1, o3, g3) && g3[0] >= 8) {
                        if (pair[0] > 0.05f && pair[0] < 8.0f) {
                            LONG bits;
                            memcpy(&bits, &pair[0], 4);
                            g_tanHRaw = bits;
                            g_tanHTick = (LONG)GetTickCount();
                        }
                    } else {
                        viewObj = 0;   /* 对象可能重建，下轮重取 */
                    }
                }
            }
        }

""" + anchor

s = s.replace(anchor, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("live FOV refresh added to bone thread")
