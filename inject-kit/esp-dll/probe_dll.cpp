#include <windows.h>
#include <stdio.h>
BOOL WINAPI DllMain(HMODULE m, DWORD r, LPVOID)
{
    if (r == DLL_PROCESS_ATTACH) {
        HANDLE h = CreateFileA("C:\\ProgramData\\esp_probe.txt", FILE_APPEND_DATA,
                               FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr, OPEN_ALWAYS,
                               FILE_ATTRIBUTE_NORMAL, nullptr);
        if (h != INVALID_HANDLE_VALUE) {
            DWORD w = 0;
            char b[64]; int n = sprintf_s(b, sizeof(b), "probe dll loaded pid=%lu\r\n", GetCurrentProcessId());
            WriteFile(h, b, (DWORD)n, &w, nullptr);
            CloseHandle(h);
        }
    }
    return TRUE;
}
