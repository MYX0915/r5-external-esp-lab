#include <windows.h>

static volatile LONG g_once = 0;

static void logline(const char* s)
{
    static char path[128];
    if (!path[0]) {
        char* p = path;
        const char* pre = "C:\\ProgramData\\esp_poc_";
        while (*pre) *p++ = *pre++;
        DWORD pid = GetCurrentProcessId();
        char tmp[16]; int n = 0;
        if (pid == 0) tmp[n++] = '0';
        while (pid) { tmp[n++] = (char)('0' + (pid % 10)); pid /= 10; }
        for (int i = n - 1; i >= 0; --i) *p++ = tmp[i];
        *p++ = '.'; *p++ = 'l'; *p++ = 'o'; *p++ = 'g'; *p = 0;
    }
    HANDLE h = CreateFileA(path, FILE_APPEND_DATA,
                           FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                           nullptr, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (h != INVALID_HANDLE_VALUE) {
        DWORD w = 0;
        WriteFile(h, s, (DWORD)lstrlenA(s), &w, nullptr);
        CloseHandle(h);
    }
}

BOOL WINAPI DllMain(HMODULE m, DWORD r, LPVOID) { return TRUE; }

extern "C" __declspec(dllexport) void EspStart(void)
{
    if (InterlockedCompareExchange(&g_once, 1, 0) != 0) return;
    logline("POC EspStart enter\r\n");
}
