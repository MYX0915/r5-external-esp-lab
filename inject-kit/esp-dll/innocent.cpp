// innocent.cpp -- 一个完全无害的 DLL，用来测试「DLL 是否被 AV 拦」
#define WIN32_LEAN_AND_MEAN
#include <windows.h>

BOOL APIENTRY DllMain(HMODULE mod, DWORD reason, LPVOID)
{
    if (reason == DLL_PROCESS_ATTACH) {
        DisableThreadLibraryCalls(mod);
    }
    return TRUE;
}
