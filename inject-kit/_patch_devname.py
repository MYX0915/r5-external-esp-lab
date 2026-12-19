import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

# 设备名/符号链接名带上代号，避免手工映射无法卸载导致的 NAME_COLLISION
old = '''    RtlInitUnicodeString(&dn, L"\\\\Device\\\\mdumpctl");
    RtlInitUnicodeString(&sl, L"\\\\??\\\\mdumpctl");'''
new = '''    /* 名字带代号：手工映射的驱动卸载不掉，固定名第二次映射会
     * STATUS_OBJECT_NAME_COLLISION (0xC0000035)。 */
    {
        WCHAR buf[64];
        int  k = 0;
        const WCHAR* devPre = L"\\\\Device\\\\mdumpctl";
        const WCHAR* symPre = L"\\\\??\\\\mdumpctl";
        ULONG g = BUILD_GEN, digits[8], nd = 0, i;
        if (g == 0) digits[nd++] = 0;
        while (g) { digits[nd++] = g % 10; g /= 10; }
        for (i = 0; devPre[i]; i++) buf[k++] = devPre[i];
        for (i = 0; i < nd; i++) buf[k++] = (WCHAR)('0' + digits[nd - 1 - i]);
        buf[k] = 0;
        RtlInitUnicodeString(&dn, buf);
        k = 0;
        for (i = 0; symPre[i]; i++) buf[k++] = symPre[i];
        for (i = 0; i < nd; i++) buf[k++] = (WCHAR)('0' + digits[nd - 1 - i]);
        buf[k] = 0;
        RtlInitUnicodeString(&sl, buf);
    }'''

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)
s = s.replace("#define BUILD_GEN 44", "#define BUILD_GEN 45")
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("device name carries gen, gen 45")
