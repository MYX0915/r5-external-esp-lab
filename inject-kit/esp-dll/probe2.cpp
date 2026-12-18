#include <windows.h>

static void wf(const char* s)
{
    HANDLE h = CreateFileA("C:\\ProgramData\\esp_probe2.txt", FILE_APPEND_DATA,
                           FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr, OPEN_ALWAYS,
                           FILE_ATTRIBUTE_NORMAL, nullptr);
    if (h != INVALID_HANDLE_VALUE) {
        DWORD w = 0, n = 0;
        while (s[n]) n++;
        WriteFile(h, s, n, &w, nullptr);
        CloseHandle(h);
    }
}

BOOL WINAPI DllMain(HMODULE m, DWORD r, LPVOID)
{
    if (r == 1) {
        wf("probe2 dllmain ok\r\n");
    }
    return TRUE;
}
