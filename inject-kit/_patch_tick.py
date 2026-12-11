import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 扫描块改成每 4 轮一次；坐标读取每轮都做
old1 = """        unsigned clen = (unsigned)(hi - g_scanAddr);
        if (clen > BONE_CHUNK) clen = BONE_CHUNK;
        if (clen < 0x2000) { Sleep(5); continue; }
        addrs[nop] = g_scanAddr; lens[nop] = clen; outs[nop] = chunk; nop++;"""
new1 = """        unsigned clen = (unsigned)(hi - g_scanAddr);
        if (clen > BONE_CHUNK) clen = BONE_CHUNK;
        if (clen < 0x2000) { Sleep(5); continue; }
        /* 坐标小块每轮都读；256KB 的扫描块每 4 轮才带一次，
         * 这样坐标刷新可以跑到 40~60Hz，而大块扫描仍然被摊薄。 */
        bool doScan = ((loops & 3) == 0);
        if (doScan) {
            addrs[nop] = g_scanAddr; lens[nop] = clen; outs[nop] = chunk;
            nop++;
        }"""
assert s.count(old1) == 1
s = s.replace(old1, new1)

old2 = """        ScanBlock(chunk, got[0], addrs[0]);
        g_scanAddr += (clen > 0x2000 ? clen - 0x2000 : clen);"""
new2 = """        if (doScan) {
            ScanBlock(chunk, got[0], addrs[0]);
            g_scanAddr += (clen > 0x2000 ? clen - 0x2000 : clen);
        }"""
assert s.count(old2) == 1
s = s.replace(old2, new2)

# 2) 其余批次索引整体前移（doScan 时偏移 1，否则 0）
s = s.replace("""            if (got[1 + i * 2] >= 12) {""",
              """            if (got[b0 + i * 2] >= 12) {""")
s = s.replace("""        float eyaw[BONE_MAXPLAYER];""",
              """        int b0 = doScan ? 1 : 0;
        float eyaw[BONE_MAXPLAYER];""")
s = s.replace("""        int base = nop;
        for (int i = 0; i < pendN; i++) {""",
              """        int base = nop;
        for (int i = 0; i < pendN; i++) {""")

# shield 读也按偏移
s = s.replace("""            if (got[2 + i * 2] >= 8)""", """            if (got[b0 + 1 + i * 2] >= 8)""")
s = s.replace("""                memcpy(&o.shield, shBuf[ei], 8);""",
              """                memcpy(&o.shield, shBuf[ei], 8);""")

# 3) 节流：正常 12ms（≈50Hz），只在大块扫描那一轮多等一点
old3 = """            DWORD wait = 60;
            if (!g_boneScan) wait = 400;
            else if (aiming) wait = 200;
            else if (agentRunning) wait = 200;
            Sleep(wait);"""
new3 = """            DWORD wait = doScan ? 40 : 12;
            if (!g_boneScan) wait = 200;
            else if (aiming) wait = 60;
            else if (agentRunning) wait = 80;
            Sleep(wait);"""
assert s.count(old3) == 1
s = s.replace(old3, new3)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("scan split + faster tick")
