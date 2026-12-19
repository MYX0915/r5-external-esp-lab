import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) ShmOpen 开头：支持环境变量 OVL_SHM_GEN 强制指定
old_head = """static bool ShmOpen()
{
    wchar_t name[64] = { 0 };
    HANDLE cur = nullptr;
    if (g_shm) return true;
"""
new_head = """static bool ShmOpen()
{
    wchar_t name[64] = { 0 };
    HANDLE cur = nullptr;
    if (g_shm) return true;

    /* 调试/强制：OVL_SHM_GEN=47 直接绑定某个代号，绕开 current 被别的
     * 实例（如 mdump_hot gen=92）抢走导致的「拿到旧副本」问题。 */
    {
        char env[32] = { 0 };
        DWORD en = GetEnvironmentVariableA("OVL_SHM_GEN", env, sizeof(env));
        if (en > 0) {
            unsigned long gg = strtoul(env, nullptr, 10);
            if (gg > 0) {
                swprintf_s(name, L"Global\\\\mdump_shm_v%lu", gg);
                g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, name);
                if (g_map) {
                    g_shmGen = gg;
                    Log("shm: forced v%lu via OVL_SHM_GEN", gg);
                    goto map_view;
                }
                Log("shm: forced v%lu failed", gg);
            }
        }
    }
"""
assert s.count(old_head) == 1
s = s.replace(old_head, new_head)

# 2) 在 g_map 定位处加 goto 标签 map_view:
old_tail = """    if (!g_map) g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, L"Global\\\\mdump_shmV1");
    if (!g_map) g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, L"mdump_shmV1");
    if (!g_map) return false;

    g_shm = (SHM_HDR*)MapViewOfFile(g_map, FILE_MAP_READ, 0, 0, sizeof(SHM_HDR));"""
new_tail = """    if (!g_map) g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, L"Global\\\\mdump_shmV1");
    if (!g_map) g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, L"mdump_shmV1");
    if (!g_map) return false;

map_view:
    g_shm = (SHM_HDR*)MapViewOfFile(g_map, FILE_MAP_READ, 0, 0, sizeof(SHM_HDR));"""
assert s.count(old_tail) == 1
s = s.replace(old_tail, new_tail)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("OVL_SHM_GEN override installed")
