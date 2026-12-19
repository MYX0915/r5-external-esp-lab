import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

# 1) 不再创建设备（手工映射驱动没有真实 DRIVER_OBJECT，IoCreateDevice 必踩空 -> 0x1E）
old = "    MdDevCreate(D);\n    ShmInit();"
new = ("    /* MdDevCreate(D);  已停用：手工映射的驱动没有真实 DRIVER_OBJECT，\n"
       "     * IoCreateDevice 会访问未初始化的 DriverExtension 直接 0x1E。\n"
       "     * IOCTL 快速通道改为「降低文件轮询间隔」这一低风险替代。 */\n"
       "    ShmInit();")
assert s.count(old) == 1
s = s.replace(old, new)

# 2) 请求轮询 8ms -> 1ms
old2 = "        SleepMs(8);\n        if ((++hb % 600) == 0) K(\"[mdump] req loop alive\\n\");"
new2 = ("        /* 轮询间隔 8ms -> 1ms：单次往返从 8~16ms 降到 1~3ms。\n"
        "         * 纯参数调整，不新增任何内核对象，风险最低。 */\n"
        "        SleepMs(1);\n"
        "        if ((++hb % 600) == 0) K(\"[mdump] req loop alive\\n\");")
assert s.count(old2) == 1
s = s.replace(old2, new2)

s = s.replace("#define BUILD_GEN 41", "#define BUILD_GEN 42")
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("device disabled, poll 8ms -> 1ms, gen 42")
