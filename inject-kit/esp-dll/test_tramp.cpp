#include <windows.h>

volatile int g_hit = 0;

extern "C" __declspec(dllexport) void target_fn(void)
{
    g_hit++;
}

extern "C" __declspec(dllexport) int get_hit(void)
{
    return g_hit;
}

extern "C" __declspec(dllexport) int __declspec(noinline) hot(int a, int b, int c, int d, int e)
{
    volatile int s = a + b + c + d + e;
    volatile int t[4];
    t[0] = 1; t[1] = 2; t[2] = 3; t[3] = 4;
    for (int i = 0; i < 4; i++) s += t[i];
    return s;
}
