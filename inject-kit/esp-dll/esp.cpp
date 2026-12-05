// esp.cpp -- in-process overlay: hook IDXGISwapChain::Present, draw enemy boxes with Direct2D
//
// build:  see build-dll.cmd  (cl /LD /EHsc)
// load:   injected by our kernel driver via LoadLibraryA shellcode
//
// reads the game's own memory directly (same process) -- no IPC, no driver round-trip

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <d3d11.h>
#include <dxgi.h>
#include <d2d1.h>
#include <math.h>
#include <stdio.h>

#pragma comment(lib, "d3d11.lib")
#pragma comment(lib, "dxgi.lib")
#pragma comment(lib, "d2d1.lib")

// ---------------- game offsets ----------------
#define RVA_ENTITY_ARRAY   0x6B515D8ULL
#define ENT_STRIDE         0x20
#define ENT_SLOTS          0x200000
#define OFF_SERIAL         0x08
#define OFF_HP             0x330
#define OFF_TEAM           0x340
#define OFF_ORIGIN         0x7830   // other players
#define OFF_CAM_ORIGIN     0x1F78   // local player camera
#define OFF_VIEWANGLES     0x25C8   // local player yaw/pitch

#define MAX_DRAW           256
#define BOX_WORLD_HEIGHT   72.0f

// ---------------- state ----------------
typedef HRESULT(__stdcall* Present_t)(IDXGISwapChain*, UINT, UINT);
static Present_t            g_present = nullptr;
static ID2D1Factory*        g_d2d = nullptr;
static ID2D1RenderTarget*   g_rt = nullptr;
static ID2D1SolidColorBrush* g_brush = nullptr;
static IDXGISwapChain*      g_sc = nullptr;
static UINT                 g_w = 0, g_h = 0;
static uintptr_t            g_base = 0;
static HMODULE              g_self = nullptr;
static volatile LONG        g_inPresent = 0;
static void LogStamp(const char* tag);

// tunables (could be a config file later)
static float g_fovH = 90.0f;
static float g_maxDistM = 400.0f;

// ---------------- small helpers ----------------
static HMODULE GetMainModule()
{
    return GetModuleHandleA(nullptr);
}

static bool SanePos(float x, float y, float z)
{
    if (x != x || y != y || z != z) return false;             // NaN
    if (fabsf(x) < 0.5f || fabsf(y) < 0.5f) return false;
    if (fabsf(x) > 200000.0f || fabsf(y) > 200000.0f || fabsf(z) > 200000.0f) return false;
    return true;
}

// ---------------- local player ----------------
struct LocalInfo
{
    uintptr_t inst;
    int team;
    float cx, cy, cz;
    float yaw, pitch;
    bool ok;
};

static bool FindLocal(LocalInfo& out)
{
    out.ok = false;
    uintptr_t arr = g_base + RVA_ENTITY_ARRAY;

    for (UINT32 i = 0; i < ENT_SLOTS / ENT_STRIDE; i++) {
        uintptr_t slot = arr + (uintptr_t)i * ENT_STRIDE;
        uintptr_t inst = *(uintptr_t*)slot;
        if (inst < 0x10000ULL || inst > 0x7FFFFFFFFFFFULL) continue;

        float cx = *(float*)(inst + OFF_CAM_ORIGIN);
        float cy = *(float*)(inst + OFF_CAM_ORIGIN + 4);
        float cz = *(float*)(inst + OFF_CAM_ORIGIN + 8);
        if (!SanePos(cx, cy, cz)) continue;

        float yaw = *(float*)(inst + OFF_VIEWANGLES);
        float pitch = *(float*)(inst + OFF_VIEWANGLES + 4);
        if (yaw != yaw || pitch != pitch) continue;
        if (pitch < -90.0f || pitch > 90.0f) continue;
        if (yaw < -360.0f || yaw > 360.0f) continue;

        int hp = *(int*)(inst + OFF_HP);
        if (hp <= 0 || hp > 300) continue;

        int team = *(int*)(inst + OFF_TEAM);
        if (team < 1 || team > 60) continue;

        out.inst = inst;
        out.team = team;
        out.cx = cx; out.cy = cy; out.cz = cz;
        out.yaw = yaw; out.pitch = pitch;
        out.ok = true;
        return true;
    }
    return false;
}

// ---------------- draw ----------------
static void EnsureRT(IDXGISwapChain* sc)
{
    ID3D11Texture2D* back = nullptr;
    if (FAILED(sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&back)) || !back) return;

    DXGI_SWAP_CHAIN_DESC desc;
    if (FAILED(sc->GetDesc(&desc))) { back->Release(); return; }

    ID3D11Device* dev = nullptr;
    if (FAILED(sc->GetDevice(__uuidof(ID3D11Device), (void**)&dev)) || !dev) { back->Release(); return; }

    IDXGISurface* surf = nullptr;
    if (FAILED(back->QueryInterface(__uuidof(IDXGISurface), (void**)&surf))) {
        dev->Release(); back->Release(); return;
    }

    if (!g_d2d) D2D1CreateFactory(D2D1_FACTORY_TYPE_SINGLE_THREADED, &g_d2d);

    D2D1_RENDER_TARGET_PROPERTIES props = D2D1::RenderTargetProperties(
        D2D1_RENDER_TARGET_TYPE_DEFAULT,
        D2D1::PixelFormat(DXGI_FORMAT_UNKNOWN, D2D1_ALPHA_MODE_PREMULTIPLIED),
        0.0f, 0.0f,
        D2D1_RENDER_TARGET_USAGE_NONE,
        D2D1_FEATURE_LEVEL_DEFAULT);

    if (g_d2d && SUCCEEDED(g_d2d->CreateDxgiSurfaceRenderTarget(surf, &props, &g_rt))) {
        g_rt->CreateSolidColorBrush(D2D1::ColorF(0, 1, 0, 1), &g_brush);
        g_w = desc.BufferDesc.Width;
        g_h = desc.BufferDesc.Height;
        g_sc = sc;
    }

    surf->Release();
    dev->Release();
    back->Release();
}

static void DrawFrame()
{
    if (!g_rt || !g_brush) return;
    if (g_w == 0 || g_h == 0) return;

    LocalInfo loc;
    if (!FindLocal(loc)) return;

    g_rt->BeginDraw();

    const float fx = (g_w / 2.0f) / tanf((g_fovH * 3.14159265f / 180.0f) / 2.0f);
    const float fovV = 2.0f * atanf(tanf((g_fovH * 3.14159265f / 180.0f) / 2.0f) * ((float)g_h / (float)g_w));
    const float fy = (g_h / 2.0f) / tanf(fovV / 2.0f);

    uintptr_t arr = g_base + RVA_ENTITY_ARRAY;
    int drawn = 0;

    for (UINT32 i = 0; i < ENT_SLOTS / ENT_STRIDE && drawn < MAX_DRAW; i++) {
        uintptr_t slot = arr + (uintptr_t)i * ENT_STRIDE;
        uintptr_t inst = *(uintptr_t*)slot;
        if (inst < 0x10000ULL || inst > 0x7FFFFFFFFFFFULL) continue;
        if (inst == loc.inst) continue;

        int hp = *(int*)(inst + OFF_HP);
        if (hp <= 0 || hp > 300) continue;

        int team = *(int*)(inst + OFF_TEAM);
        if (team < 1 || team > 60) continue;
        if (team == loc.team) continue;

        float ex = *(float*)(inst + OFF_ORIGIN);
        float ey = *(float*)(inst + OFF_ORIGIN + 4);
        float ez = *(float*)(inst + OFF_ORIGIN + 8);
        if (!SanePos(ex, ey, ez)) continue;

        float dx = ex - loc.cx;
        float dy = ey - loc.cy;
        float dz = ez - loc.cz;
        float horiz = sqrtf(dx * dx + dy * dy);
        if (horiz < 1.0f) continue;
        float dist = sqrtf(dx * dx + dy * dy + dz * dz);
        float distM = dist / 39.37f;
        if (distM > g_maxDistM) continue;

        float tYaw = atan2f(dy, dx) * 180.0f / 3.14159265f;
        float tPitch = -atan2f(dz, horiz) * 180.0f / 3.14159265f;

        float dYaw = tYaw - loc.yaw;
        while (dYaw > 180.0f) dYaw -= 360.0f;
        while (dYaw < -180.0f) dYaw += 360.0f;
        float dPitch = tPitch - loc.pitch;

        if (fabsf(dYaw) > (g_fovH / 2.0f + 10.0f)) continue;

        float sx = (g_w / 2.0f) + tanf(dYaw * 3.14159265f / 180.0f) * fx;
        float sy = (g_h / 2.0f) - tanf(dPitch * 3.14159265f / 180.0f) * fy;

        float boxH = (BOX_WORLD_HEIGHT / dist) * fy;
        if (boxH < 4.0f || boxH > g_h * 2.0f) continue;
        float boxW = boxH * 0.45f;

        float x0 = sx - boxW / 2.0f;
        float y0 = sy - boxH / 2.0f;
        if (x0 > g_w || (x0 + boxW) < 0) continue;
        if (y0 > g_h || (y0 + boxH) < 0) continue;

        // color by distance
        float t = distM / g_maxDistM;
        if (t < 0.0f) t = 0.0f;
        if (t > 1.0f) t = 1.0f;
        float r = t, g = 1.0f - t * 0.5f, b = 0.2f;
        g_brush->SetColor(D2D1::ColorF(r, g, b, 1.0f));

        D2D1_RECT_F rc = D2D1::RectF(x0, y0, x0 + boxW, y0 + boxH);
        g_rt->DrawRectangle(rc, g_brush, 2.0f);

        // health bar
        float hpH = boxH * (hp > 100 ? 1.0f : (hp / 100.0f));
        g_brush->SetColor(D2D1::ColorF(hp > 40 ? 0.2f : 1.0f, hp > 40 ? 1.0f : 0.2f, 0.2f, 1.0f));
        g_rt->DrawLine(D2D1::Point2F(x0 - 5.0f, y0 + boxH),
                       D2D1::Point2F(x0 - 5.0f, y0 + boxH - hpH), g_brush, 3.0f);

        drawn++;
    }

    g_rt->EndDraw();
}

// ---------------- Present hook ----------------
static HRESULT __stdcall hkPresent(IDXGISwapChain* sc, UINT sync, UINT flags)
{
    if (InterlockedExchange(&g_inPresent, 1) == 0) {
        __try {
            if (sc != g_sc || !g_rt) EnsureRT(sc);
            DrawFrame();
        } __except (EXCEPTION_EXECUTE_HANDLER) {
            // a bad read must not take the game down
        }
        InterlockedExchange(&g_inPresent, 0);
    }
    return g_present(sc, sync, flags);
}

// ---------------- init ----------------
static DWORD WINAPI InitThread(LPVOID)
{
    while (!g_base) {
        g_base = (uintptr_t)GetMainModule();
        if (!g_base) Sleep(200);
    }

    // dummy window + swapchain to steal the Present vtable
    WNDCLASSEXA wc = { 0 };
    wc.cbSize = sizeof(wc);
    wc.lpfnWndProc = DefWindowProcA;
    wc.hInstance = g_self;
    wc.lpszClassName = "esp_dummy";
    RegisterClassExA(&wc);

    HWND hwnd = CreateWindowExA(0, "esp_dummy", "", WS_OVERLAPPEDWINDOW,
                                0, 0, 4, 4, nullptr, nullptr, g_self, nullptr);
    if (!hwnd) return 0;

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

    IDXGISwapChain* dsc = nullptr;
    ID3D11Device* dev = nullptr;
    ID3D11DeviceContext* ctx = nullptr;
    D3D_FEATURE_LEVEL fl;

    HRESULT hr = D3D11CreateDeviceAndSwapChain(
        nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, 0, nullptr, 0,
        D3D11_SDK_VERSION, &sd, &dsc, &dev, &fl, &ctx);

    if (FAILED(hr) || !dsc) {
        if (hwnd) DestroyWindow(hwnd);
        return 0;
    }

    void** vt = *(void***)dsc;
    g_present = (Present_t)vt[8];

    DWORD oldProt = 0;
    if (VirtualProtect(&vt[8], sizeof(void*), PAGE_READWRITE, &oldProt)) {
        vt[8] = (void*)hkPresent;
        VirtualProtect(&vt[8], sizeof(void*), oldProt, &oldProt);
    }

    ctx->Release();
    dev->Release();
    dsc->Release();
    DestroyWindow(hwnd);
    UnregisterClassA("esp_dummy", g_self);
    LogStamp("hook_installed");
    return 0;
}

static void LogStamp(const char* tag)
{
    char buf[512];
    DWORD pid = GetCurrentProcessId();
    HMODULE main = GetModuleHandleA(nullptr);
    int n = wsprintfA(buf, "%s pid=%lu self=0x%llX main=0x%llX tick=%lu\r\n",
                      tag, pid,
                      (unsigned long long)(uintptr_t)GetModuleHandleA("esp.dll"),
                      (unsigned long long)(uintptr_t)main,
                      GetTickCount());
    HANDLE h = CreateFileA("C:\\ProgramData\\esp_loaded.txt",
                           FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE,
                           nullptr, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (h != INVALID_HANDLE_VALUE) {
        DWORD w = 0;
        SetFilePointer(h, 0, nullptr, FILE_END);
        WriteFile(h, buf, (DWORD)n, &w, nullptr);
        CloseHandle(h);
    }
}

BOOL APIENTRY DllMain(HMODULE mod, DWORD reason, LPVOID)
{
    if (reason == DLL_PROCESS_ATTACH) {
        g_self = mod;
        DisableThreadLibraryCalls(mod);
        LogStamp("attach");
        HANDLE h = CreateThread(nullptr, 0, InitThread, nullptr, 0, nullptr);
        if (h) CloseHandle(h);
        else LogStamp("thread_fail");
    }
    return TRUE;
}
