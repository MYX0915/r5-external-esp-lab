import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 函数作用域静态量
if "static unsigned long long g_viewObj = 0;" not in s:
    anchor = "    int tick = 0;"
    assert s.count(anchor) == 1
    s = s.replace(anchor,
                  "    static unsigned long long g_viewObj = 0;\n"
                  "    static unsigned long long g_modBase = 0;\n"
                  "    static BYTE  tanBuf[8];\n" + anchor)

# 2) 去掉块内的局部 static，改用全局
s = s.replace("""        if ((tick % 20) == 0) {   /* 约 0.3s 一次，开镜切换要及时跟上 */
            static unsigned long long viewObj = 0;
            static unsigned long long modBase = 0;""",
              """        if ((tick % 20) == 0) {""")

for a, b in (("if (!modBase) {", "if (!g_modBase) {"),
             ("if (lastMb) modBase = _strtoui64(lastMb, nullptr, 16);",
              "if (lastMb) g_modBase = _strtoui64(lastMb, nullptr, 16);"),
             ("if (modBase) {", "if (g_modBase) {"),
             ("if (!viewObj) {", "if (!g_viewObj) {"),
             ("{ modBase + 0x5269E40 }", "{ g_modBase + 0x5269E40 }"),
             ("(BYTE*)&viewObj", "(BYTE*)&g_viewObj"),
             ("if (viewObj < 0x10000ULL ||\n                            viewObj >= 0x0000800000000000ULL)\n                            viewObj = 0;",
              "if (g_viewObj < 0x10000ULL ||\n                            g_viewObj >= 0x0000800000000000ULL)\n                            g_viewObj = 0;")):
    s = s.replace(a, b)

# 3) 删掉旧的「每 20 tick 单独读 tanH」段落（改为每轮走主批次）
old_block_start = "                if (viewObj) {"
i = s.find(old_block_start)
if i > 0:
    j = s.find("                }", s.find("viewObj = 0;   /* 对象可能重建，下轮重取 */", i))
    if j > 0:
        j = s.find("\n", j) + 1
        s = s[:i] + s[j:]

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("step1 done; viewObj global:", "g_viewObj = 0;" in s)
