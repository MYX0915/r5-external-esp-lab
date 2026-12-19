import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = """            DWORD wait = doScan ? 24 : 1;
            if (!g_boneScan) wait = 200;
            else if (aiming) wait = 60;
            else if (agentRunning) wait = 80;
            Sleep(wait);"""

new = """            DWORD wait = doScan ? 24 : 1;
            if (!g_boneScan) wait = 200;
            else if (aiming) wait = 60;
            else if (agentRunning) wait = 80;
            /* 非扫描轮用 Sleep(0) 让出时间片（不真正睡觉），把采样率从
             * ~110Hz（Sleep(1) 的定时器粒度）提到 200Hz+，渲染帧也能跟上。
             * 扫描轮/延迟档仍然 Sleep，避免 CPU 打满。 */
            if (!doScan && !aiming && !agentRunning && g_boneScan) {
                Sleep(0);
            } else {
                Sleep(wait);
            }"""

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("sample pacing: Sleep(0) on non-scan ticks")
