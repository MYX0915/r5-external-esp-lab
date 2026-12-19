import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 找到自旋版块，替换回原始版
start = s.find("        // 渲染锁帧：把本帧剩余时间睡掉，避免全速 while 抢 CPU")
assert start > 0
end_marker = "            QueryPerformanceCounter(&prev);\n        }\n"
end = s.find(end_marker, start)
assert end > 0
end += len(end_marker)

new = """        // 渲染锁帧：把本帧剩余时间睡掉，避免全速 while 抢 CPU
        if (g_fpsCap > 0) {
            LARGE_INTEGER now;
            QueryPerformanceCounter(&now);
            double elapsed = (double)(now.QuadPart - prev.QuadPart) / (double)freq.QuadPart;
            double target = 1.0 / (double)g_fpsCap;
            if (elapsed < target) {
                Sleep((DWORD)((target - elapsed) * 1000.0));
            }
            QueryPerformanceCounter(&prev);
        }
"""
s = s[:start] + new + s[end:]
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("reverted to plain Sleep-based fps cap")
