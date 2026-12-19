#include <windows.h>

__declspec(dllexport) volatile LONG g_hit = 0;

BOOL WINAPI DllMain(HMODULE m, DWORD r, LPVOID) { return TRUE; }

extern "C" __declspec(dllexport) void EspStart(void)
{
    InterlockedIncrement(&g_hit);
}
