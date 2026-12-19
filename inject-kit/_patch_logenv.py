import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

i = s.find("ovl_dbg.txt")
print("context:", repr(s[i - 90:i + 40]))

# 把硬编码的 MYX 路径改成 %TEMP% 环境变量 + 文件名
old = r'C:\Users\MYX\AppData\Local\Temp\ovl_dbg.txt'
print("old in file:", old in s)

new_code = '''static void Log(const char* fmt, ...)
{
    FILE* f = nullptr;
    {
        char tp[512];
        DWORD tn = GetEnvironmentVariableA("TEMP", tp, (DWORD)sizeof(tp));
        if (tn == 0 || tn >= (DWORD)sizeof(tp))
            tn = GetEnvironmentVariableA("TMP", tp, (DWORD)sizeof(tp));
        if (tn > 0 && tn < (DWORD)sizeof(tp) - 16) {
            strcat_s(tp, sizeof(tp), "\\\\ovl_dbg.txt");
            fopen_s(&f, tp, "a");
        }
    }
    if (!f) return;'''

old_head = '''static void Log(const char* fmt, ...)
{
    FILE* f = nullptr;
    fopen_s(&f, "''' + old.replace("\\", "\\\\") + '''", "a");
    if (!f) return;'''

if old_head in s:
    s = s.replace(old_head, new_code, 1)
    io.open(p, "w", encoding="utf-8", newline="").write(s)
    print("replaced with %TEMP% lookup")
else:
    # 直接按实际文本找
    print("head not found, trying raw match")
    j = s.find("fopen_s(&f, \"")
    print(repr(s[j:j + 120]))
