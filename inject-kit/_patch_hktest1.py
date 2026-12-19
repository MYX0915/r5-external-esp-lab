import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\hktest.cpp"
s = io.open(p, encoding="utf-8").read()

# DllMain 里不要做任何可能进入 loader lock 的操作（CreateFileA/WriteFile）
# 只保留 DisableThreadLibraryCalls + CreateThread
old = '''BOOL APIENTRY DllMain(HMODULE mod, DWORD reason, LPVOID)
{
    if (reason == DLL_PROCESS_ATTACH) {
        DisableThreadLibraryCalls(mod);
        Logf("DllMain attach pid=%lu\\r\\n", GetCurrentProcessId());
        HANDLE t = CreateThread(nullptr, 0, hook_thread, nullptr, 0, nullptr);
        if (t) CloseHandle(t);
    }
    return TRUE;
}'''

new = '''BOOL APIENTRY DllMain(HMODULE mod, DWORD reason, LPVOID)
{
    if (reason == DLL_PROCESS_ATTACH) {
        /* 在 loader lock 里：只做安全的操作（DisableThreadLibraryCalls + CreateThread）。
         * 所有 File I/O 都放到 hook_thread 里做，避免 loader lock 死锁导致加载失败。 */
        DisableThreadLibraryCalls(mod);
        HANDLE t = CreateThread(nullptr, 0, hook_thread, nullptr, 0, nullptr);
        if (t) CloseHandle(t);
    }
    return TRUE;
}'''
assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

# hook_thread 里加一句日志确认它跑起来了
old2 = '    Logf("hook_thread start\\r\\n");'
new2 = '    Logf("hook_thread start pid=%lu\\r\\n", GetCurrentProcessId());'
assert s.count(old2) == 1
s = s.replace(old2, new2)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("DllMain: no file IO in loader lock")
