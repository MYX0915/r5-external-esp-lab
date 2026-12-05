// ovl.cpp -- external ESP overlay: ImGui + D3D11 layered window + kernel shared memory
//
// 视觉规范 v1.0
//   敌人 #FF3B3B / 友方 #4A9DFF / 物资 #FFD166 / 补给仓 #3FFFB5 / 死亡盒 #B794F6
//   距离分级：0~50 完整  50~150 简化  150~300 极简  >300 关闭
//   绘制顺序：连线 -> 方框 -> 血条/图标 -> 文字 -> 菜单
//
// 数据来自驱动共享内存 Global\mdump_shmV1（布局必须与 test/mdump.c 的 SHM 一致）

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <dwmapi.h>
#include <d3d11.h>
#include <dxgi.h>
#include <stdio.h>
#include <math.h>
#include <string.h>

#include "../../refs/echo_apex/imgui/imgui.h"
#include "../../refs/echo_apex/imgui/imgui_impl_win32.h"
#include "../../refs/echo_apex/imgui/imgui_impl_dx11.h"

#pragma comment(lib, "Dwmapi.lib")
#pragma comment(lib, "d3d11.lib")
#pragma comment(lib, "dxgi.lib")

// ---------------- 共享内存布局 ----------------
#define SHM_NAME    L"Global\\mdump_shmV1"
#define SHM_MAXENT  128
#define SHM_BONEMAX 18
#ifndef SHM_MAGIC
#define SHM_MAGIC 0x4853444DUL
#endif
#define SHM_VER_EXPECT 2   // 驱动侧 SHM_ENT 64 字节 / SHM_MAXENT 128

#pragma pack(push, 8)
struct SHM_ENT {
    unsigned long long Inst;   // +0x00
    float X, Y, Z;             // +0x08
    int   Hp;                  // +0x14
    int   Team;                // +0x18
    unsigned long Kind;        // +0x1C 0=玩家 1=物资 2=交互物 3=其它
    char  Name[24];            // +0x20
    unsigned long Pad[2];      // +0x38
};                             // 64 字节

struct SHM_HDR {
    volatile LONG Seq;         // +0x00
    unsigned long Magic;       // +0x04
    unsigned long Version;     // +0x08
    unsigned long Count;       // +0x0C
    float Cam[3];              // +0x10
    float Ang[3];              // +0x1C  [0]=pitch [1]=yaw
    float Pos[3];              // +0x28
    unsigned long Pad0;        // +0x34
    unsigned long long LocalInst; // +0x38
    unsigned long long Tick;      // +0x40
    unsigned long Ok;          // +0x48
    unsigned long Pad1;        // +0x4C
    SHM_ENT Ent[SHM_MAXENT];   // +0x50   128*64 = 0x2000 -> 0x2050
};
#pragma pack(pop)

struct Snap {
    unsigned long count, ok;
    float cam[3], ang[3];
    SHM_ENT ent[SHM_MAXENT];
};

// ---------------- 视觉规范 ----------------
#define COL_ENEMY     IM_COL32(255, 59, 59, 255)    // #FF3B3B
#define COL_TEAM      IM_COL32(74, 157, 255, 255)   // #4A9DFF
#define COL_LOOT      IM_COL32(255, 209, 102, 255)  // #FFD166
#define COL_SUPPLY    IM_COL32(63, 255, 181, 255)   // #3FFFB5
#define COL_TRAP      IM_COL32(183, 148, 246, 255)  // #B794F6
#define COL_TEXT      IM_COL32(255, 255, 255, 255)  // #FFFFFF
#define COL_DEBUG     IM_COL32(0, 255, 180, 200)

// Apex 角色站立高度（世界单位）。m_vecAbsOrigin 是脚底，头顶要自己加。
#define ENT_HEIGHT    72.0f

// ---------------- 全局 ----------------
static ID3D11Device*           g_dev = nullptr;
static ID3D11DeviceContext*    g_ctx = nullptr;
static IDXGISwapChain*         g_sc = nullptr;
static ID3D11RenderTargetView* g_rtv = nullptr;
static HWND                    g_win = nullptr;
static HWND                    g_game = nullptr;

static bool     g_shm_bad = false;
static HANDLE   g_map = nullptr;
static SHM_HDR* g_shm = nullptr;

static int g_w = 0, g_h = 0;

// 可调参数（菜单里改）
static float g_fovH      = 90.0f;
static float g_maxEnt    = 300.0f;   // 玩家最大距离
static float g_maxLoot   = 120.0f;   // 物资最大距离
static float g_thick     = 1.5f;
static bool  g_enemy     = true;
static bool  g_team      = true;
static bool  g_snap      = true;
static int   g_snapMax   = 3;
static bool  g_loot      = true;
static bool  g_headDot   = true;
static bool  g_showMenu  = false;
static bool  g_debug     = true;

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
// 驱动每代写自己的段，并把这个代号发布到 mdump_shm_current。
// 先读代号再打开对应段，旧实例（无法卸载）写自己的段也不会污染。
static bool ShmOpen()
{
    wchar_t name[64] = { 0 };
    HANDLE cur = nullptr;
    if (g_shm) return true;

    cur = OpenFileMappingW(FILE_MAP_READ, FALSE, L"Global\\mdump_shm_current");
    if (!cur) cur = OpenFileMappingW(FILE_MAP_READ, FALSE, L"mdump_shm_current");
    if (cur) {
        unsigned long* cv = (unsigned long*)MapViewOfFile(cur, FILE_MAP_READ, 0, 0, 8);
        if (cv) {
            unsigned long magic = cv[0], gen = cv[1];
            if (magic == SHM_MAGIC && gen > 0 && gen < 100000) {
                swprintf_s(name, L"Global\\mdump_shm_v%lu", gen);
                g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, name);
                if (!g_map) {
                    swprintf_s(name, L"mdump_shm_v%lu", gen);
                    g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, name);
                }
            }
            UnmapViewOfFile(cv);
        }
        CloseHandle(cur);
    }
    if (!g_map) g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, SHM_NAME);
    if (!g_map) g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, L"mdump_shmV1");
    if (!g_map) return false;
    g_shm = (SHM_HDR*)MapViewOfFile(g_map, FILE_MAP_READ, 0, 0, sizeof(SHM_HDR));
    if (!g_shm) { CloseHandle(g_map); g_map = nullptr; return false; }
    Log("shm ok magic=0x%X ver=%lu", g_shm->Magic, g_shm->Version);
    if (g_shm->Version != SHM_VER_EXPECT) {
        Log("shm VERSION MISMATCH: got %lu expect %d (driver too old)", g_shm->Version, SHM_VER_EXPECT);
        g_shm_bad = true;
    } else {
        g_shm_bad = false;
    }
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

// ---------------- D3D / 窗口 ----------------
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
    SetWindowPos(g_win, HWND_TOPMOST, tl.x, tl.y, w, h, SWP_NOACTIVATE | SWP_SHOWWINDOW);
}

static void SetClickThrough(bool on)
{
    LONG_PTR st = GetWindowLongPtrA(g_win, GWL_EXSTYLE);
    if (on) SetWindowLongPtrA(g_win, GWL_EXSTYLE, st | WS_EX_TRANSPARENT);
    else     SetWindowLongPtrA(g_win, GWL_EXSTYLE, st & ~WS_EX_TRANSPARENT);
}

// ---------------- W2S ----------------
struct Proj { float fx, fy; };

static bool W2S(const float cam[3], const float ang[3], float wx, float wy, float wz,
                const Proj& pr, float& ox, float& oy)
{
    float dx = wx - cam[0], dy = wy - cam[1], dz = wz - cam[2];
    float horiz = sqrtf(dx * dx + dy * dy);
    if (horiz < 1.0f) return false;
    float tYaw = atan2f(dy, dx) * 180.0f / 3.14159265f;
    float tPitch = -atan2f(dz, horiz) * 180.0f / 3.14159265f;
    float dYaw = tYaw - ang[1];
    while (dYaw > 180.0f) dYaw -= 360.0f;
    while (dYaw < -180.0f) dYaw += 360.0f;
    float dPitch = tPitch - ang[0];
    if (fabsf(dYaw) > 85.0f) return false;
    ox = (g_w / 2.0f) + tanf(dYaw * 3.14159265f / 180.0f) * pr.fx;
    oy = (g_h / 2.0f) - tanf(dPitch * 3.14159265f / 180.0f) * pr.fy;
    return true;
}

// 血条渐变：红 -> 黄 -> 绿
static ImU32 HpColor(float frac)
{
    if (frac < 0.0f) frac = 0.0f;
    if (frac > 1.0f) frac = 1.0f;
    int r, g;
    if (frac < 0.5f) { r = 255; g = (int)(frac * 2.0f * 214.0f); }
    else { r = (int)(255.0f - (frac - 0.5f) * 2.0f * 196.0f); g = 255; }
    return IM_COL32(r, g, 59, 255);
}

// ---------------- 绘制 ----------------
struct EntDraw {
    int   idx;
    float distM;
    float sx;        // 水平中心（脚底与头顶的 x 相同）
    float syFeet;    // 脚底屏幕 y（m_vecAbsOrigin 投影）
    float syHead;    // 头顶屏幕 y（origin.z + ENT_HEIGHT 投影）
    float boxW;
    bool  enemy;
};

static void DrawFrame()
{
    float clear[4] = { 0.f, 0.f, 0.f, 0.f };
    g_ctx->OMSetRenderTargets(1, &g_rtv, nullptr);
    g_ctx->ClearRenderTargetView(g_rtv, clear);

    ImGui_ImplDX11_NewFrame();
    ImGui_ImplWin32_NewFrame();
    ImGui::NewFrame();

    Snap s;
    bool have = ShmRead(s) && s.ok && s.count;
    ImDrawList* dl = ImGui::GetBackgroundDrawList();

    if (have) {
        const float fovRad = g_fovH * 3.14159265f / 180.0f;
        Proj pr;
        pr.fx = (g_w / 2.0f) / tanf(fovRad / 2.0f);
        float fovV = 2.0f * atanf(tanf(fovRad / 2.0f) * ((float)g_h / (float)g_w));
        pr.fy = (g_h / 2.0f) / tanf(fovV / 2.0f);

        EntDraw arr[SHM_MAXENT];
        int nEnt = 0;
        int nEnemy = 0;
        int drawn = 0;
        int myTeam = -1;

        // ---- 第一遍：算出屏幕位置，玩家实体优先 ----
        for (unsigned i = 0; i < s.count; i++) {
            const SHM_ENT& e = s.ent[i];
            if (e.Kind != 0) continue;          // 先处理玩家类
            if (e.Hp <= 0) continue;
            if (myTeam < 0 && e.Team > 0) { /* 队伍靠 overlay 选项控制 */ }

            float dx = e.X - s.cam[0], dy = e.Y - s.cam[1], dz = e.Z - s.cam[2];
            float dist = sqrtf(dx * dx + dy * dy + dz * dz);
            float distM = dist / 39.37f;
            if (distM > g_maxEnt) continue;

            /* 投影脚底与头顶两个点，而不是「原点 + 按距离估算高度」。
             * m_vecAbsOrigin 是脚底，原来以脚底为中心画框会让框下移半个身高，
             * 距离越近越明显。两点投影同时天然处理了俯仰角造成的纵向压缩。 */
            float sxF, syF, sxH, syH;
            if (!W2S(s.cam, s.ang, e.X, e.Y, e.Z, pr, sxF, syF)) continue;
            if (!W2S(s.cam, s.ang, e.X, e.Y, e.Z + ENT_HEIGHT, pr, sxH, syH)) continue;

            float boxH = syF - syH;
            if (boxH < 4.0f || boxH > g_h * 2.0f) continue;
            float boxW = boxH * 0.45f;
            if (sxF + boxW < 0 || sxF - boxW > g_w) continue;
            if (syF < 0 || syH > g_h) continue;

            EntDraw d;
            d.idx = (int)i;
            d.distM = distM;
            d.sx = sxF;
            d.syFeet = syF;
            d.syHead = syH;
            d.boxW = boxW;
            d.enemy = true;
            arr[nEnt++] = d;
            if (d.enemy && nEnemy < g_snapMax) nEnemy++;
        }

        // ---- 第二层：连线（最底层）----
        if (g_snap) {
            int cnt = 0;
            for (int i = 0; i < nEnt && cnt < g_snapMax; i++) {
                EntDraw& d = arr[i];
                if (!d.enemy) continue;
                int alpha = (int)(160.0f * (1.0f - d.distM / g_maxEnt));
                if (alpha < 30) alpha = 30;
                ImU32 c = IM_COL32(255, 59, 59, alpha);
                dl->AddLine(ImVec2(g_w / 2.0f, (float)g_h),
                            ImVec2(d.sx, d.syFeet), c, 0.8f);
                cnt++;
            }
        }

        // ---- 第三层：方框 + 血条 + 头部标记 ----
        for (int i = 0; i < nEnt; i++) {
            EntDraw& d = arr[i];
            const SHM_ENT& e = s.ent[d.idx];
            float x0 = d.sx - d.boxW / 2.0f;
            float y0 = d.syHead;            // 顶部 = 头顶投影
            float x1 = x0 + d.boxW;
            float y1 = d.syFeet;            // 底部 = 脚底投影

            if (d.enemy) {
                if (!g_enemy) continue;
                dl->AddRect(ImVec2(x0, y0), ImVec2(x1, y1), COL_ENEMY, 0.f, 0, g_thick);
            } else {
                if (!g_team) continue;
                dl->AddRect(ImVec2(x0, y0), ImVec2(x1, y1), COL_TEAM, 0.f, 0, g_thick);
            }

            // 血条
            float frac = e.Hp > 100 ? 1.0f : e.Hp / 100.0f;
            float barH = y1 - y0;
            float hpH = barH * frac;
            dl->AddRectFilled(ImVec2(x0 - 5.0f, y1 - hpH), ImVec2(x0 - 2.0f, y1), HpColor(frac));

            // 头部标记（仅敌人且 150m 内）
            if (g_headDot && d.enemy && d.distM < 150.0f) {
                float r = 10.0f + 6.0f * (1.0f - d.distM / 150.0f);
                dl->AddCircle(ImVec2(d.sx, d.syHead), r, COL_ENEMY, 16, 1.2f);
            }
        }

        // ---- 第四层：文字（按距离分级）----
        for (int i = 0; i < nEnt; i++) {
            EntDraw& d = arr[i];
            const SHM_ENT& e = s.ent[d.idx];
            float x0 = d.sx - d.boxW / 2.0f;
            float y0 = d.syHead;

            if (d.distM <= 50.0f) {
                char t[64];
                sprintf_s(t, "%s %dm", e.Name[0] ? e.Name : "", (int)d.distM);
                dl->AddText(ImVec2(x0, y0 - 16.0f), COL_TEXT, t);
            } else if (d.distM <= 150.0f) {
                char t[32];
                sprintf_s(t, "%dm", (int)d.distM);
                dl->AddText(ImVec2(x0, y0 - 16.0f), COL_TEXT, t);
            } else if (d.distM <= 300.0f) {
                char t[32];
                sprintf_s(t, "%dm", (int)d.distM);
                dl->AddText(ImVec2(d.sx - 8.0f, y0 - 14.0f), COL_TEXT, t);
            }
            drawn++;
        }

        // ---- 物资 / 交互物 ----
        if (g_loot) {
            int nLoot = 0;
            for (unsigned i = 0; i < s.count && nLoot < 20; i++) {
                const SHM_ENT& e = s.ent[i];
                if (e.Kind == 0) continue;
                float dx = e.X - s.cam[0], dy = e.Y - s.cam[1], dz = e.Z - s.cam[2];
                float distM = sqrtf(dx * dx + dy * dy + dz * dz) / 39.37f;
                if (distM > g_maxLoot) continue;
                float sx, sy;
                if (!W2S(s.cam, s.ang, e.X, e.Y, e.Z, pr, sx, sy)) continue;
                if (sx < 0 || sx > g_w || sy < 0 || sy > g_h) continue;

                ImU32 col = (e.Kind == 1) ? COL_LOOT : COL_SUPPLY;
                const char* tag = (e.Kind == 1) ? "+" : "?";
                if (strstr(e.Name, "death_box")) { col = COL_TRAP; tag = "X"; }
                else if (strstr(e.Name, "survival")) { col = COL_LOOT; tag = "+"; }

                dl->AddText(ImVec2(sx - 4.0f, sy - 8.0f), col, tag);
                char t[48];
                sprintf_s(t, "%dm", (int)distM);
                dl->AddText(ImVec2(sx + 6.0f, sy - 8.0f), COL_TEXT, t);
                nLoot++;
            }
        }

        if (g_debug) {
            char st[160];
            sprintf_s(st, "ent=%lu draw=%d  yaw=%.0f pitch=%.0f  fps=%.0f",
                      s.count, drawn, s.ang[1], s.ang[0], ImGui::GetIO().Framerate);
            dl->AddText(ImVec2(8, 8), COL_DEBUG, st);
        }
    } else if (g_shm_bad) {
        char m[160];
        sprintf_s(m, "driver/overlay mismatch: shm ver=%lu, expect %d - remap mdump.sys",
                  g_shm ? g_shm->Version : 0UL, SHM_VER_EXPECT);
        dl->AddText(ImVec2(8, 8), IM_COL32(255, 80, 80, 240), m);
    } else {
        const char* msg = g_shm ? "waiting for entities (enter training range)"
                                : "shared memory not found - is the driver loaded?";
        dl->AddText(ImVec2(8, 8), IM_COL32(255, 180, 0, 220), msg);
    }

    // ---- 菜单（顶层）----
    if (g_showMenu) {
        ImGui::SetNextWindowSize(ImVec2(360, 420), ImGuiCond_FirstUseEver);
        ImGui::Begin("mdump ESP", &g_showMenu);
        ImGui::Checkbox("敌人", &g_enemy);
        ImGui::Checkbox("队友", &g_team);
        ImGui::Checkbox("连线", &g_snap);
        ImGui::SliderInt("连线数", &g_snapMax, 1, 10);
        ImGui::Checkbox("头部标记", &g_headDot);
        ImGui::Checkbox("物资", &g_loot);
        ImGui::Checkbox("调试信息", &g_debug);
        ImGui::SliderFloat("FOV(水平)", &g_fovH, 60.0f, 140.0f, "%.0f");
        ImGui::SliderFloat("玩家距离", &g_maxEnt, 50.0f, 500.0f, "%.0fm");
        ImGui::SliderFloat("物资距离", &g_maxLoot, 20.0f, 300.0f, "%.0fm");
        ImGui::SliderFloat("线宽", &g_thick, 0.5f, 4.0f, "%.1f");
        ImGui::Separator();
        ImGui::Text("INSERT 开关菜单   END 退出");
        ImGui::End();
    }

    ImGui::Render();
    ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
    g_sc->Present(0, 0);
}

// ---------------- main ----------------
int main(int argc, char** argv)
{
    // DPI 感知：必须在任何窗口创建前
    {
        HMODULE u32 = GetModuleHandleW(L"user32.dll");
        if (u32) {
            typedef BOOL (WINAPI *PFN_SPDAC)(HANDLE);
            PFN_SPDAC p = (PFN_SPDAC)GetProcAddress(u32, "SetProcessDpiAwarenessContext");
            if (p) { if (!p((HANDLE)(LONG_PTR)-4)) p((HANDLE)(LONG_PTR)-3); }
            else {
                BOOL (WINAPI *q)(void) = (BOOL (WINAPI*)(void))GetProcAddress(u32, "SetProcessDPIAware");
                if (q) q();
            }
        }
    }
    DeleteFileA("C:\\ProgramData\\ovl_log.txt");

    for (int i = 1; i < argc; i++) {
        if (!_stricmp(argv[i], "-fov") && i + 1 < argc) g_fovH = (float)atof(argv[++i]);
        else if (!_stricmp(argv[i], "-max") && i + 1 < argc) g_maxEnt = (float)atof(argv[++i]);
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
    Log("overlay running fov=%.1f max=%.0f", g_fovH, g_maxEnt);

    bool prevIns = false;
    MSG msg;
    for (;;) {
        while (PeekMessageA(&msg, nullptr, 0, 0, PM_REMOVE)) {
            if (msg.message == WM_QUIT) goto done;
            TranslateMessage(&msg);
            DispatchMessageA(&msg);
        }
        if (GetAsyncKeyState(VK_END) & 0x8000) break;

        bool ins = (GetAsyncKeyState(VK_INSERT) & 0x8000) != 0;
        if (ins && !prevIns) { g_showMenu = !g_showMenu; SetClickThrough(!g_showMenu); }
        prevIns = ins;

        if (!g_shm) ShmOpen();
        SyncWindow();
        DrawFrame();
    }
done:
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
