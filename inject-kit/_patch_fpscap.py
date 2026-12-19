import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = """        // 渲染锁帧：把本帧剩余时间睡掉，避免全速 while 抢 CPU
        if (g_fpsCap > 0) {
            LARGE_INTEGER now;
            QueryPerformanceCounter(&now);
            double elapsed = (double)(now.QuadPart - prev.QuadPart) / (double)freq.QuadPart;
            double target = 1.0 / (double)g_fpsCap;
            if (elapsed < target) {
                Sleep((DWORD)((target - elapsed) * 1000.0));
            }
            QueryPerformanceCounter(&prev);
        }"""

new = """        // 渲染锁帧：把本帧剩余时间睡掉，避免全速 while 抢 CPU
        // Sleep 的粒度是 1ms（timeBeginPeriod(1)），直接 Sleep((DWORD)ms) 会
        // 因为取整把帧率拉低（118 目标实际跑 107）。这里改成：
        //   先 Sleep(整数毫秒 - 1)，剩下的用 YieldProcessor 自旋补到目标时刻。
        if (g_fpsCap > 0) {
            LARGE_INTEGER now;
            QueryPerformanceCounter(&now);
            double elapsed = (double)(now.QuadPart - prev.QuadPart) / (double)freq.QuadPart;
            double target = 1.0 / (double)g_fpsCap;
            if (elapsed < target) {
                double remainMs = (target - elapsed) * 1000.0;
                if (remainMs >= 2.0) {
                    Sleep((DWORD)(remainMs - 1.0));
                }
                /* 自旋补齐最后 <1ms 的余量，保证帧间隔贴近 target */
                for (;;) {
                    LARGE_INTEGER t;
                    QueryPerformanceCounter(&t);
                    double e2 = (double)(t.QuadPart - prev.QuadPart) / (double)freq.QuadPart;
                    if (e2 >= target) break;
                    YieldProcessor();
                }
            }
            QueryPerformanceCounter(&prev);
        }"""

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("fps cap: sleep + spin-to-deadline")
