import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) viewObj / modBase 提到函数作用域，供批次使用
old_decl = """        /* ---- 每 120 tick 刷新一次实时 FOV ---- */
        if ((tick % 20) == 0) {
            static unsigned long long viewObj = 0;
            static unsigned long long modBase = 0;"""
new_decl = """        /* ---- 实时 FOV：对象指针偶尔刷新，tanH 每轮都读 ---- */
        if ((tick % 20) == 0) {"""
assert s.count(old_decl) == 1
s = s.replace(old_decl, new_decl)

# 在上面补函数作用域静态量
anchor = "    int tick = 0;"
assert s.count(anchor) == 1
s = s.replace(anchor,
              "    static unsigned long long g_viewObj = 0;\n"
              "    static unsigned long long g_modBase = 0;\n"
              "    static BYTE  tanBuf[8];\n" + anchor)

# 2) 把原来的局部变量名改成全局名
s = s.replace("            if (!modBase) {", "            if (!g_modBase) {")
s = s.replace("                        if (lastMb) modBase = _strtoui64(lastMb, nullptr, 16);",
              "                        if (lastMb) g_modBase = _strtoui64(lastMb, nullptr, 16);")
s = s.replace("            if (modBase) {", "            if (g_modBase) {")
s = s.replace("                if (!viewObj) {", "                if (!g_viewObj) {")
s = s.replace("unsigned long long a2[1] = { modBase + 0x5269E40 };",
              "unsigned long long a2[1] = { g_modBase + 0x5269E40 };")
s = s.replace("BYTE* o2[1] = { (BYTE*)&viewObj };", "BYTE* o2[1] = { (BYTE*)&g_viewObj };")
s = s.replace("""                        if (viewObj < 0x10000ULL ||
                            viewObj >= 0x0000800000000000ULL)
                            viewObj = 0;""",
              """                        if (g_viewObj < 0x10000ULL ||
                            g_viewObj >= 0x0000800000000000ULL)
                            g_viewObj = 0;""")
s = s.replace("""                if (viewObj) {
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
                }""", "")

# 3) 主批次里追加 tanH 读，并在解析处更新
old_add = """            /* 候选骨骼数组（每轮最多 4 份） */
            int base = nop;"""
new_add = """            /* 实时 FOV：每轮都读一次（8 字节，几乎零成本） */
            int tanIdx = -1;
            if (g_viewObj) {
                tanIdx = nop;
                addrs[nop] = g_viewObj + 0xD0;
                lens[nop] = 8;
                outs[nop] = tanBuf;
                nop++;
            }

            /* 候选骨骼数组（每轮最多 4 份） */
            int base = nop;"""
assert s.count(old_add) == 1
s = s.replace(old_add, new_add)

old_parse = "        int b0 = doScan ? 1 : 0;"
new_parse = """        if (tanIdx >= 0 && got[tanIdx] >= 8) {
            float tv;
            memcpy(&tv, tanBuf, 4);
            if (tv > 0.05f && tv < 8.0f) {
                LONG bits;
                memcpy(&bits, &tv, 4);
                g_tanHRaw = bits;
                g_tanHTick = (LONG)GetTickCount();
            }
        }

        int b0 = doScan ? 1 : 0;"""
assert s.count(old_parse) == 1
s = s.replace(old_parse, new_parse)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("tanH read moved into per-tick batch")
