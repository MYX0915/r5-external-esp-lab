import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 全局计数器
old_g = "static volatile LONG           g_arenaHits = 0;"
if s.count(old_g) != 1:
    # 找现有声明形式
    import re
    m = re.search(r"static[^\n]*g_arenaHits[^\n]*;", s)
    print("现有声明:", m.group(0) if m else "未找到")
    old_g = m.group(0) if m else None
assert old_g
s = s.replace(old_g, old_g + "\nstatic volatile LONG g_rmOk = 0;    /* 渲染矩阵成功发布次数 */\nstatic volatile LONG g_rmMiss = 0;  /* 没有可用槽的次数 */", 1)

# 2) 发布成功处计数
s = s.replace("""                ReleaseSRWLockExclusive(&g_arenaLock);
                InterlockedIncrement(&g_arenaHits);""",
              """                ReleaseSRWLockExclusive(&g_arenaLock);
                InterlockedIncrement(&g_arenaHits);
                InterlockedIncrement(&g_rmOk);""")

# 3) 选不到槽时计数
s = s.replace("""                if (best < 0) continue;
""",
              """                if (best < 0) { InterlockedIncrement(&g_rmMiss); continue; }
""", 1)

# 4) 心跳里输出并清零
s = s.replace('''                Log("bone arr=%ld pend=%d scan=0x%llX win=%d out=%d "
                    "i0=0x%llX v=%d sh=%d/%d",''',
              '''                Log("bone arr=%ld pend=%d scan=0x%llX win=%d out=%d "
                    "i0=0x%llX v=%d sh=%d/%d rm=%ld miss=%ld",''')

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("counters added (partial)")
