// ovl.cpp -- external overlay: ImGui + D3D11 layered window, data from kernel shared memory
//
// 结构照 refs\echo_apex\src\overlay.cpp 的做法（D3D11CreateDeviceAndSwapChain +
// DwmExtendFrameIntoClientArea + SetLayeredWindowAttributes），只把数据源换成
// 驱动发布的共享内存 mdump_shmV1，不再走驱动 IPC。
//
// 构建：build-ovl.cmd

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <dwmapi.h>
#include <d3d11.h>
#include <dxgi.h>
#include <stdio.h>
#include <math.h>

#include "../../refs/echo_apex/imgui/imgui.h"
#include "../../refs/echo_apex/imgui/imgui_impl_win32.h"
#include "../../refs/echo_apex/imgui/imgui_impl_dx11.h"

#pragma comment(lib, "Dwmapi.lib")
#pragma comment(lib, "d3d11.lib")
#pragma comment(lib, "dxgi.lib")

// ---------------- 共享内存布局（必须与 test/mdump.c 的 SHM 一致）----------------
#define SHM_NAME   L"Global\\mdump_shmV1"
#define SHM_MAXENT 64
#define SHM_BONEMAX 18

#pragma pack(push, 8)
struct SHM_ENT {
    unsigned long long Inst;   // +0x00
    float X, Y, Z;             // +0x08
    int   Hp;                  // +0x14
    int   Team;                // +0x18
    unsigned long Pad;         // +0x1C
};
struct SHM_HDR {
    volatile LONG  Seq;        // +0x00 奇数=写入中
    unsigned long  Magic;      // +0x04
    unsigned long  Version;    // +0x08
    unsigned long  Count;      // +0x0C
    float Cam[3];              // +0x10
    float Ang[3];              // +0x1C  [0]=pitch [1]=yaw
    float Pos[3];              // +0x28
    unsigned long  Pad0;       // +0x34
    unsigned long long LocalInst; // +0x38
    unsigned long long Tick;      // +0x40
    unsigned long  Ok;         // +0x48
    unsigned long  Pad1;       // +0x4C
    SHM_ENT Ent[SHM_MAXENT];   // +0x50
    unsigned long  BoneOk[SHM_MAXENT];            // +0x850
    float Bones[SHM_MAXENT][SHM_BONEMAX][3];      // +0x950
};
#pragma pack(pop)

struct Snap {
    unsigned long count, ok;
    float cam[3], ang[3];
    SHM_ENT ent[SHM_MAXENT];
    unsigned long boneOk[SHM_MAXENT];
    float bones[SHM_MAXENT][SHM_BONEMAX][3];
};

// ---------------- 全局 ----------------
static ID3D11Device*           g_dev = nullptr;
static ID3D11DeviceContext*    g_ctx = nullptr;
static IDXGISwapChain*         g_sc = nullptr;
static ID3D11RenderTargetView* g_rtv = nullptr;
static HWND                    g_win = nullptr;
static HWND                    g_game = nullptr;

static HANDLE   g_map = nullptr;
static SHM_HDR* g_shm = nullptr;

static float g_fovH = 90.0f;
static float g_maxDist = 400.0f;
static bool  g_showHp = true;
static bool  g_showDist = true;
static bool  g_showBones = true;
static bool  g_alive = true;

static int g_w = 0, g_h = 0;

// ---------------- 日志 ----------------
static void Log(const char* fmt, ...)
{
    FILE* f = nullptr;
    fopen_s(&f, "C:\\ProgramData\\ovl_log.txt", "a");
    if (!f) return;
    va_list ap; va_start(ap, fmt);
    vfprintf(f, fmt, ap);
    va_end(ap);
    fputc('\n', f);
    fclose(f);
}

// ---------------- 共享内存 ----------------
static bool ShmOpen()
{
    if (g_shm) return true;
    g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, SHM_NAME);
    if (!g_map) g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, L"mdump_shmV1");
    if (!g_map) return false;
    g_shm = (SHM_HDR*)MapViewOfFile(g_map, FILE_MAP_READ, 0, 0, sizeof(SHM_HDR));
    if (!g_shm) { CloseHandle(g_map); g_map = nullptr; return false; }
    Log("shm ok magic=0x%X ver=%lu", g_shm->Magic, g_shm->Version);
    return true;
}

static bool ShmRead(Snap& s)
{
    if (!g_shm) return false;
    for (int t = 0; t < 4; t++) {
        LONG a = g_shm->Seq;
        if (a & 1) { YieldProcessor(); continue; }
        s.count = g_shm->Count;
        s.ok = g_shm->Ok;
        memcpy(s.cam, g_shm->Cam, sizeof(s.cam));
        memcpy(s.ang, g_shm->Ang, sizeof(s.ang));
        if (s.count > SHM_MAXENT) s.count = SHM_MAXENT;
        memcpy(s.ent, g_shm->Ent, sizeof(SHM_ENT) * s.count);
        memcpy(s.boneOk, g_shm->BoneOk, sizeof(unsigned long) * s.count);
        memcpy(s.bones, g_shm->Bones, sizeof(float) * SHM_BONEMAX * 3 * s.count);
        if (g_shm->Seq == a) return true;
    }
    return false;
}

// ---------------- 找游戏窗口 ----------------
static BOOL CALLBACK EnumProc(HWND h, LPARAM lp)
{
    DWORD pid = 0;
    GetWindowThreadProcessId(h, &pid);
    if (!pid) return TRUE;
    HANDLE p = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
    if (!p) return TRUE;
    char name[MAX_PATH] = { 0 };
    DWORD n = MAX_PATH;
    BOOL ok = QueryFullProcessImageNameA(p, 0, name, &n);
    CloseHandle(p);
    if (ok && strstr(name, "r5apex") && IsWindowVisible(h) && GetWindow(h, GW_OWNER) == nullptr) {
        *(HWND*)lp = h;
        return FALSE;
    }
    return TRUE;
}
static HWND FindGame()
{
    HWND h = nullptr;
    EnumWindows(EnumProc, (LPARAM)&h);
    return h;
}

// ---------------- 初始化 ----------------
static bool InitWindow()
{
    WNDCLASSEXA wc = { sizeof(wc) };
    wc.lpfnWndProc = DefWindowProcA;
    wc.hInstance = GetModuleHandleA(nullptr);
    wc.lpszClassName = "mdump_ovl";
    RegisterClassExA(&wc);

    g_w = GetSystemMetrics(SM_CXSCREEN);
    g_h = GetSystemMetrics(SM_CYSCREEN);

    g_win = CreateWindowExA(
        WS_EX_LAYERED | WS_EX_TOOLWINDOW | WS_EX_TRANSPARENT | WS_EX_NOACTIVATE,
        "mdump_ovl", "mdump overlay", WS_POPUP,
        0, 0, g_w, g_h, nullptr, nullptr, wc.hInstance, nullptr);
    if (!g_win) { Log("CreateWindowEx 0x%X", GetLastError()); return false; }

    // 依附到游戏窗口，跟随移动
    g_game = FindGame();
    if (g_game) SetWindowLongPtrA(g_win, GWLP_HWNDPARENT, (LONG_PTR)g_game);

    SetLayeredWindowAttributes(g_win, 0, 255, LWA_ALPHA);
    MARGINS m = { -1, -1, -1, -1 };
    DwmExtendFrameIntoClientArea(g_win, &m);

    ShowWindow(g_win, SW_SHOW);
    UpdateWindow(g_win);
    Log("window ok game=%p", g_game);
    return true;
}

static bool InitD3D()
{
    DXGI_SWAP_CHAIN_DESC sd;
    ZeroMemory(&sd, sizeof(sd));
    sd.BufferCount = 2;
    sd.BufferDesc.Width = 0;
    sd.BufferDesc.Height = 0;
    sd.BufferDesc.Format = DXGI_FORMAT_R8G8B8A8_UNORM;
    sd.BufferDesc.RefreshRate.Numerator = 60;
    sd.BufferDesc.RefreshRate.Denominator = 1;
    sd.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
    sd.OutputWindow = g_win;
    sd.SampleDesc.Count = 1;
    sd.Windowed = TRUE;
    sd.SwapEffect = DXGI_SWAP_EFFECT_DISCARD;

    D3D_FEATURE_LEVEL fl;
    HRESULT hr = D3D11CreateDeviceAndSwapChain(
        nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, 0, nullptr, 0,
        D3D11_SDK_VERSION, &sd, &g_sc, &g_dev, &fl, &g_ctx);
    if (FAILED(hr)) { Log("D3D11CreateDeviceAndSwapChain 0x%X", hr); return false; }

    ID3D11Texture2D* back = nullptr;
    g_sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&back);
    if (back) { g_dev->CreateRenderTargetView(back, nullptr, &g_rtv); back->Release(); }

    Log("d3d ok %dx%d", g_w, g_h);
    return true;
}

// ---------------- 窗口跟随 ----------------
static void SyncWindow()
{
    if (!g_game || !IsWindow(g_game) || !IsWindowVisible(g_game)) {
        g_game = FindGame();
        if (!g_game) return;
        SetWindowLongPtrA(g_win, GWLP_HWNDPARENT, (LONG_PTR)g_game);
    }
    RECT r;
    if (!GetClientRect(g_game, &r)) return;
    POINT tl = { 0, 0 };
    ClientToScreen(g_game, &tl);
    int w = r.right - r.left, h = r.bottom - r.top;
    if (w <= 0 || h <= 0) return;
    if (w != g_w || h != g_h) { g_w = w; g_h = h; }
    SetWindowPos(g_win, HWND_TOPMOST, tl.x, tl.y, w, h,
                 SWP_NOACTIVATE | SWP_SHOWWINDOW);
}


// 骨骼连线（按 UC 公开骨骼表）
static const int kBoneLinks[][2] = {
    {0,1},{1,2},{2,3},{3,4},{4,5},              // 头-颈-胸-腰-胯
    {2,6},{6,7},{7,8},                          // 左臂
    {2,9},{9,10},{10,11},                       // 右臂
    {5,12},{12,13},{13,14},                     // 左腿
    {5,15},{15,16},{16,17},                     // 右腿
};

// 单点世界转屏幕；返回 false 表示在背后或超出视野
static bool W2S(const float cam[3], const float ang[3],
                float wx, float wy, float wz,
                float fx, float fy, float& outX, float& outY)
{
    float dx = wx - cam[0], dy = wy - cam[1], dz = wz - cam[2];
    float horiz = sqrtf(dx*dx + dy*dy);
    if (horiz < 1.0f) return false;
    float tYaw = atan2f(dy, dx) * 180.0f / 3.14159265f;
    float tPitch = -atan2f(dz, horiz) * 180.0f / 3.14159265f;
    float dYaw = tYaw - ang[1];
    while (dYaw > 180.0f) dYaw -= 360.0f;
    while (dYaw < -180.0f) dYaw += 360.0f;
    float dPitch = tPitch - ang[0];
    if (fabsf(dYaw) > 85.0f) return false;
    outX = (g_w / 2.0f) + tanf(dYaw * 3.14159265f / 180.0f) * fx;
    outY = (g_h / 2.0f) - tanf(dPitch * 3.14159265f / 180.0f) * fy;
    return true;
}

// ---------------- 绘制一帧 ----------------
static void DrawFrame()
{
    float clear[4] = { 0.f, 0.f, 0.f, 0.f };
    g_ctx->OMSetRenderTargets(1, &g_rtv, nullptr);
    g_ctx->ClearRenderTargetView(g_rtv, clear);

    ImGui_ImplDX11_NewFrame();
    ImGui_ImplWin32_NewFrame();
    ImGui::NewFrame();

    Snap s;
    if (ShmRead(s) && s.ok && s.count) {
        ImDrawList* dl = ImGui::GetBackgroundDrawList();

        const float fovRad = g_fovH * 3.14159265f / 180.0f;
        const float fx = (g_w / 2.0f) / tanf(fovRad / 2.0f);
        const float fovV = 2.0f * atanf(tanf(fovRad / 2.0f) * ((float)g_h / (float)g_w));
        const float fy = (g_h / 2.0f) / tanf(fovV / 2.0f);

        int drawn = 0;
        for (unsigned i = 0; i < s.count; i++) {
            const SHM_ENT& e = s.ent[i];
            // 过滤全部交给驱动侧（配置文件可调）；overlay 只做最基本的有效性检查，
            // 避免把训练场假人（team 97）这类实体误排掉
            if (e.Hp <= 0) continue;

            float dx = e.X - s.cam[0];
            float dy = e.Y - s.cam[1];
            float dz = e.Z - s.cam[2];
            float horiz = sqrtf(dx * dx + dy * dy);
            if (horiz < 1.0f) continue;
            float dist = sqrtf(dx * dx + dy * dy + dz * dz);
            float distM = dist / 39.37f;
            if (distM > g_maxDist) continue;

            float tYaw = atan2f(dy, dx) * 180.0f / 3.14159265f;
            float tPitch = -atan2f(dz, horiz) * 180.0f / 3.14159265f;

            float dYaw = tYaw - s.ang[1];
            while (dYaw > 180.0f) dYaw -= 360.0f;
            while (dYaw < -180.0f) dYaw += 360.0f;
            float dPitch = tPitch - s.ang[0];

            if (fabsf(dYaw) > (g_fovH / 2.0f + 10.0f)) continue;

            float sx = (g_w / 2.0f) + tanf(dYaw * 3.14159265f / 180.0f) * fx;
            float sy = (g_h / 2.0f) - tanf(dPitch * 3.14159265f / 180.0f) * fy;

            float boxH = (72.0f / dist) * fy;
            if (boxH < 4.0f || boxH > g_h * 2.0f) continue;
            float boxW = boxH * 0.45f;

            float x0 = sx - boxW / 2.0f, y0 = sy - boxH / 2.0f;
            if (x0 > g_w || x0 + boxW < 0) continue;
            if (y0 > g_h || y0 + boxH < 0) continue;

            float t = distM / g_maxDist;
            if (t > 1.0f) t = 1.0f;
            ImU32 col = IM_COL32((int)(t * 255), (int)((1.0f - t * 0.5f) * 255), 51, 255);

            dl->AddRect(ImVec2(x0, y0), ImVec2(x0 + boxW, y0 + boxH), col, 0.f, 0, 2.0f);

            if (g_showHp) {
                float hpH = boxH * (e.Hp > 100 ? 1.0f : e.Hp / 100.0f);
                ImU32 hc = (e.Hp > 40) ? IM_COL32(51, 255, 51, 255) : IM_COL32(255, 51, 51, 255);
                dl->AddRectFilled(ImVec2(x0 - 6, y0 + boxH - hpH), ImVec2(x0 - 3, y0 + boxH), hc);
            }
            if (g_showDist) {
                char buf[32];
                sprintf_s(buf, "%.0fm", distM);
                dl->AddText(ImVec2(x0, y0 - 14), IM_COL32(255, 255, 255, 220), buf);
            }

            if (g_showBones && i < SHM_MAXENT && s.boneOk[i] >= 6) {
                ImU32 bc = IM_COL32(0, 220, 255, 200);
                float px[SHM_BONEMAX], py[SHM_BONEMAX];
                bool pok[SHM_BONEMAX];
                for (int b = 0; b < SHM_BONEMAX; b++) {
                    const float* bp = s.bones[i][b];
                    if (bp[0] == 0.0f && bp[1] == 0.0f && bp[2] == 0.0f) { pok[b] = false; continue; }
                    pok[b] = W2S(s.cam, s.ang, bp[0], bp[1], bp[2], fx, fy, px[b], py[b]);
                }
                for (int l = 0; l < (int)(sizeof(kBoneLinks)/sizeof(kBoneLinks[0])); l++) {
                    int a1 = kBoneLinks[l][0], a2 = kBoneLinks[l][1];
                    if (pok[a1] && pok[a2])
                        dl->AddLine(ImVec2(px[a1], py[a1]), ImVec2(px[a2], py[a2]), bc, 1.5f);
                }
            }
            drawn++;
        }

        // 左上角状态
        char st[128];
        sprintf_s(st, "mdump ovl  %.0f fps  ent=%lu  draw=%d  yaw=%.0f pitch=%.0f",
                  ImGui::GetIO().Framerate, s.count, drawn, s.ang[1], s.ang[0]);
        dl->AddText(ImVec2(8, 8), IM_COL32(0, 255, 180, 200), st);
    } else {
        ImDrawList* dl = ImGui::GetBackgroundDrawList();
        const char* msg = g_shm ? "waiting for entities (drive into training range)"
                                : "shared memory mdump_shmV1 not found - is the driver loaded?";
        dl->AddText(ImVec2(8, 8), IM_COL32(255, 180, 0, 220), msg);
    }

    ImGui::Render();
    ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
    g_sc->Present(0, 0);
}

// ---------------- main ----------------
int main(int argc, char** argv)
{
    // 必须最先设置：否则在 125% 缩放的屏幕上，进程会被虚拟化成 1536x864，
    // 而游戏实际渲染在 1920x1080，方框坐标会整体偏移
    {
        HMODULE u32 = GetModuleHandleW(L"user32.dll");
        if (u32) {
            typedef BOOL (WINAPI *PFN_SPDAC)(HANDLE);
            PFN_SPDAC p = (PFN_SPDAC)GetProcAddress(u32, "SetProcessDpiAwarenessContext");
            if (p) {
                // DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 = -4
                if (!p((HANDLE)(LONG_PTR)-4)) p((HANDLE)(LONG_PTR)-3);
            } else {
                BOOL (WINAPI *q)(void) = (BOOL (WINAPI*)(void))GetProcAddress(u32, "SetProcessDPIAware");
                if (q) q();
            }
        }
    }
    DeleteFileA("C:\\ProgramData\\ovl_log.txt");

    for (int i = 1; i < argc; i++) {
        if (!_stricmp(argv[i], "-fov") && i + 1 < argc) g_fovH = (float)atof(argv[++i]);
        else if (!_stricmp(argv[i], "-max") && i + 1 < argc) g_maxDist = (float)atof(argv[++i]);
        else if (!_stricmp(argv[i], "-nohp")) g_showHp = false;
        else if (!_stricmp(argv[i], "-nodist")) g_showDist = false;
        else if (!_stricmp(argv[i], "-nobones")) g_showBones = false;
    }

    if (!InitWindow()) return 1;
    if (!InitD3D()) return 1;

    IMGUI_CHECKVERSION();
    ImGui::CreateContext();
    ImGuiIO& io = ImGui::GetIO();
    io.IniFilename = nullptr;
    io.ConfigFlags |= ImGuiConfigFlags_NavEnableKeyboard;
    ImGui::StyleColorsDark();
    if (!ImGui_ImplWin32_Init(g_win)) { Log("ImGui_ImplWin32_Init failed"); return 1; }
    if (!ImGui_ImplDX11_Init(g_dev, g_ctx)) { Log("ImGui_ImplDX11_Init failed"); return 1; }

    ShmOpen();
    Log("overlay running  fov=%.1f max=%.0f", g_fovH, g_maxDist);

    MSG msg;
    while (g_alive) {
        while (PeekMessageA(&msg, nullptr, 0, 0, PM_REMOVE)) {
            if (msg.message == WM_QUIT) { g_alive = false; break; }
            TranslateMessage(&msg);
            DispatchMessageA(&msg);
        }
        if (GetAsyncKeyState(VK_END) & 0x8000) break;
        if (!g_shm) ShmOpen();
        SyncWindow();
        DrawFrame();
    }

    ImGui_ImplDX11_Shutdown();
    ImGui_ImplWin32_Shutdown();
    ImGui::DestroyContext();
    if (g_rtv) g_rtv->Release();
    if (g_sc) g_sc->Release();
    if (g_ctx) g_ctx->Release();
    if (g_dev) g_dev->Release();
    Log("exit");
    return 0;
}
