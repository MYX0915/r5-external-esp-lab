// hktest.cpp -- 最小 Present hook 验证 DLL（不绘制，只写日志）
// 目标：确认在 Apex（D3D12）进程内，hook IDXGISwapChain::Present (vtable index 8) 能命中。
//
// 做法：
//   1) DllMain: 写日志
//   2) 后台线程：建一个 dummy 的 D3D11 swapchain（只为了拿 IDXGISwapChain 的 vtable）
//      → 读 vtable[8] 得到 Present 原地址 → 替换成 hkPresent
//   3) hkPresent 被调用时写一次日志（含计数），然后调用原 Present
//
// 注意：D3D12 游戏也用同一个 DXGI swapchain vtable → hook 点通用。
//       我们只是 hook 它的 vtable 项（内存页），不改游戏代码。
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <d3d11.h>
#include <dxgi.h>
#include <stdio.h>

#pragma comment(lib, "d3d11.lib")
#pragma comment(lib, "dxgi.lib")

static void Logf(const char *fmt, ...)
{
    char buf[512];
    va_list ap;
    va_start(ap, fmt);
    int n = _vsnprintf_s(buf, sizeof(buf), _TRUNCATE, fmt, ap);
    va_end(ap);
    HANDLE h = CreateFileA("C:\\ProgramData\\hktest.log", FILE_APPEND_DATA,
                           FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr,
                           OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (h != INVALID_HANDLE_VALUE) {
        DWORD w = 0;
        WriteFile(h, buf, (DWORD)n, &w, nullptr);
        CloseHandle(h);
    }
}

typedef HRESULT(__stdcall *Present_t)(IDXGISwapChain *, UINT, UINT);
static Present_t g_present = nullptr;
static volatile LONG g_hits = 0;

static HRESULT __stdcall hkPresent(IDXGISwapChain *sc, UINT sync, UINT flags)
{
    LONG n = InterlockedIncrement(&g_hits);
    if (n == 1 || (n % 500) == 0) {
        DWORD pid = GetCurrentProcessId();
        DWORD tid = GetCurrentThreadId();
        Logf("hit #%ld pid=%lu tid=%lu sc=%p sync=%u flags=0x%X\r\n",
             n, pid, tid, (void *)sc, sync, flags);
    }
    return g_present(sc, sync, flags);
}

static DWORD WINAPI hook_thread(LPVOID)
{
    Logf("hook_thread start pid=%lu\r\n", GetCurrentProcessId());

    WNDCLASSEXA wc = { 0 };
    wc.cbSize = sizeof(wc);
    wc.lpfnWndProc = DefWindowProcA;
    wc.hInstance = GetModuleHandleA(nullptr);
    wc.lpszClassName = "hktest_dummy";
    RegisterClassExA(&wc);
    HWND hwnd = CreateWindowExA(0, "hktest_dummy", "", WS_OVERLAPPEDWINDOW,
                                0, 0, 4, 4, nullptr, nullptr, wc.hInstance, nullptr);
    if (!hwnd) { Logf("CreateWindow failed err=%lu\r\n", GetLastError()); return 0; }

    DXGI_SWAP_CHAIN_DESC sd = { 0 };
    sd.BufferCount = 1;
    sd.BufferDesc.Width = 4;
    sd.BufferDesc.Height = 4;
    sd.BufferDesc.Format = DXGI_FORMAT_R8G8B8A8_UNORM;
    sd.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
    sd.OutputWindow = hwnd;
    sd.SampleDesc.Count = 1;
    sd.Windowed = TRUE;
    sd.SwapEffect = DXGI_SWAP_EFFECT_DISCARD;

    IDXGISwapChain *dsc = nullptr;
    ID3D11Device *dev = nullptr;
    ID3D11DeviceContext *ctx = nullptr;
    D3D_FEATURE_LEVEL fl;
    HRESULT hr = D3D11CreateDeviceAndSwapChain(
        nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, 0, nullptr, 0,
        D3D11_SDK_VERSION, &sd, &dsc, &dev, &fl, &ctx);
    if (FAILED(hr) || !dsc) {
        Logf("D3D11 dummy failed hr=0x%08X\r\n", (unsigned)hr);
        DestroyWindow(hwnd);
        return 0;
    }
    Logf("dummy swapchain ok %p, D3D_FEATURE_LEVEL=0x%X\r\n", (void *)dsc, (unsigned)fl);

    void **vt = *(void ***)dsc;
    Logf("vtable=%p  vt[8]=%p\r\n", (void *)vt, vt[8]);

    g_present = (Present_t)vt[8];
    DWORD old = 0;
    if (VirtualProtect(&vt[8], sizeof(void *), PAGE_READWRITE, &old)) {
        vt[8] = (void *)hkPresent;
        VirtualProtect(&vt[8], sizeof(void *), old, &old);
        Logf("hook installed: orig=%p new=%p\r\n", (void *)g_present, (void *)hkPresent);
    } else {
        Logf("VirtualProtect failed err=%lu\r\n", GetLastError());
    }

    ctx->Release();
    dev->Release();
    dsc->Release();
    DestroyWindow(hwnd);
    return 0;
}

BOOL APIENTRY DllMain(HMODULE mod, DWORD reason, LPVOID)
{
    if (reason == DLL_PROCESS_ATTACH) {
        /* 在 loader lock 里：只做安全的操作（DisableThreadLibraryCalls + CreateThread）。
         * 所有 File I/O 都放到 hook_thread 里做，避免 loader lock 死锁导致加载失败。 */
        DisableThreadLibraryCalls(mod);
        HANDLE t = CreateThread(nullptr, 0, hook_thread, nullptr, 0, nullptr);
        if (t) CloseHandle(t);
    }
    return TRUE;
}
