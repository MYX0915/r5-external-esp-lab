import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = """        g_ctl = CreateFileW(L"\\\\\\\\.\\\\mdumpctl", GENERIC_READ | GENERIC_WRITE,
                            0, nullptr, OPEN_EXISTING, 0, nullptr);
        Log("ioctl device: %s", (g_ctl == INVALID_HANDLE_VALUE) ? "unavailable"
                                                                : "open");"""
new = """        /* 设备名带代号（驱动侧 \\.\mdumpctlNN），从高到低探一遍；
         * 兼容旧的无后缀名。 */
        wchar_t path[64];
        for (int g = 60; g >= 30 && g_ctl == INVALID_HANDLE_VALUE; g--) {
            swprintf_s(path, L"\\\\\\\\.\\\\mdumpctl%d", g);
            g_ctl = CreateFileW(path, GENERIC_READ | GENERIC_WRITE, 0, nullptr,
                                OPEN_EXISTING, 0, nullptr);
            if (g_ctl != INVALID_HANDLE_VALUE) {
                Log("ioctl device: open (%d)", g);
                break;
            }
        }
        if (g_ctl == INVALID_HANDLE_VALUE) {
            g_ctl = CreateFileW(L"\\\\\\\\.\\\\mdumpctl",
                                GENERIC_READ | GENERIC_WRITE, 0, nullptr,
                                OPEN_EXISTING, 0, nullptr);
            Log("ioctl device: %s",
                (g_ctl == INVALID_HANDLE_VALUE) ? "unavailable" : "open (plain)");
        }"""
assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("overlay probes gen-suffixed device names")
