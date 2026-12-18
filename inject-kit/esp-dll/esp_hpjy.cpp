// esp_hpjy.cpp -- 内部 overlay：DXGI Present hook + ImGui（D3D11）
//   注入后在同进程直接读内存（无驱动往返 / 无 IPC），每帧 Present 前画 ESP。
//   构建： build-esp-hpjy.cmd
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <d3d11.h>
#include <dxgi.h>
#include <d3dcompiler.h>
#include <stdint.h>
#include <stdio.h>
#include <math.h>
#include <string.h>
#include "imgui.h"
#include "imgui_impl_win32.h"
#include "imgui_impl_dx11.h"

#pragma comment(lib, "d3d11.lib")
#pragma comment(lib, "dxgi.lib")

static void LogLine(const char *s)
{
    static char path[160] = "";
    if (!path[0]) {
        char *p = path;
        const char *pre = "C:\\ProgramData\\esp_hpjy_";
        while (*pre) *p++ = *pre++;
        DWORD pid = GetCurrentProcessId();
        char tmp[16]; int n = 0;
        if (pid == 0) tmp[n++] = '0';
        while (pid) { tmp[n++] = (char)('0' + (pid % 10)); pid /= 10; }
        for (int i = n - 1; i >= 0; --i) *p++ = tmp[i];
        *p++ = '.'; *p++ = 'l'; *p++ = 'o'; *p++ = 'g'; *p = 0;
    }
    HANDLE h = CreateFileA(path, FILE_APPEND_DATA,
                           FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr, OPEN_ALWAYS,
                           FILE_ATTRIBUTE_NORMAL, nullptr);
    if (h != INVALID_HANDLE_VALUE) {
        DWORD w = 0;
        const char *q = s; while (*q) q++;
        WriteFile(h, s, (DWORD)(q - s), &w, nullptr);
        CloseHandle(h);
    }
}

static char *ap_s(char *p, const char *s) { while (*s) *p++ = *s++; return p; }
static char *ap_hex(char *p, unsigned long long v)
{
    const char *d = "0123456789ABCDEF";
    char tmp[16]; int n = 0;
    if (!v) { *p++ = '0'; return p; }
    while (v) { tmp[n++] = d[v & 15]; v >>= 4; }
    while (n) *p++ = tmp[--n];
    return p;
}

// ---------------- 游戏偏移（与 tools/overlay_esp.py 一致） ----------------
static const uint64_t LP_ADDR = 0x57B1A280ULL;
#define OFF_LP_PC      0x30
#define OFF_PC_PAWN    0x668
#define OFF_PC_MGR     0x688
#define OFF_PAWN_CLS   0x10
#define OFF_PAWN_LEVEL 0x20
#define OFF_LEVEL_ARR  0xA0
#define OFF_PAWN_POS   0x180
#define OFF_PAWN_HP    0x1060
#define OFF_PAWN_ARM   0x2828
#define OFF_PAWN_PS    0x5F8
#define OFF_PAWN_DYING 0x2698
#define OFF_PAWN_MESH  0x660
#define OFF_PS_TEAM    0x7DC
#define OFF_PS_LIVE    0x1648
#define OFF_MESH_TF    0x1F0
#define OFF_MESH_BONES 0x1058
#define OFF_CAM_CACHE  0x640
#define MAXE 96

static const int SKEL_POINTS[17] = {6, 5, 4, 3, 1, 14, 15, 16, 35, 36, 37, 55, 56, 57, 59, 60, 61};
static const int SKEL_LINKS[16][2] = {
    {6, 5}, {5, 4}, {4, 3}, {3, 1}, {4, 14}, {14, 15}, {15, 16}, {4, 35}, {35, 36}, {36, 37},
    {1, 55}, {55, 56}, {56, 57}, {1, 59}, {59, 60}, {60, 61}
};

// ---------------- 数据 ----------------
struct Ent {
    uint64_t o;
    float p[3];
    float hp, hpmax, body, head;
    int team;
    bool dying, self;
    int nb;
    int bid[17];
    float bw[17][3];
};
static Ent g_e[MAXE];
static int g_ne = 0;
static float g_loc[3], g_rot[3], g_fov = 103.0f;
static float g_view[4][4];

static inline float rd_f(uint64_t a) { return *(volatile float*)a; }
static inline uint64_t rd_q(uint64_t a) { return *(volatile uint64_t*)a; }
static inline uint32_t rd_u(uint64_t a) { return *(volatile uint32_t*)a; }
static inline uint8_t rd_b(uint64_t a) { return *(volatile uint8_t*)a; }

static void qrot(const float q[4], const float v[3], float out[3])
{
    float x = q[0], y = q[1], z = q[2], w = q[3];
    float cx = y * v[2] - z * v[1];
    float cy = z * v[0] - x * v[2];
    float cz = x * v[1] - y * v[0];
    float tx = 2 * cx, ty = 2 * cy, tz = 2 * cz;
    float ux = y * tz - z * ty;
    float uy = z * tx - x * tz;
    float uz = x * ty - y * tx;
    out[0] = v[0] + w * tx + ux;
    out[1] = v[1] + w * ty + uy;
    out[2] = v[2] + w * tz + uz;
}

static void make_view(const float *pos, float pitch, float yaw, float roll, float m[4][4])
{
    const float D = 3.14159265358979f / 180.0f;
    float sp = sinf(pitch * D), cp = cosf(pitch * D);
    float sy = sinf(yaw * D), cy = cosf(yaw * D);
    float sr = sinf(roll * D), cr = cosf(roll * D);
    float fwd[3] = {cp * cy, cp * sy, sp};
    float right[3] = {-sy, cy, 0};
    float up[3] = {-sp * cy, -sp * sy, cp};
    if (roll != 0.0f) {
        float r2[3] = {cr * right[0] + sr * up[0], cr * right[1] + sr * up[1], cr * right[2] + sr * up[2]};
        float u2[3] = {-sr * right[0] + cr * up[0], -sr * right[1] + cr * up[1], -sr * right[2] + cr * up[2]};
        memcpy(right, r2, sizeof(r2));
        memcpy(up, u2, sizeof(u2));
    }
    float a[3][3];
    memcpy(a[0], fwd, 12); memcpy(a[1], right, 12); memcpy(a[2], up, 12);
    for (int i = 0; i < 3; i++) {
        m[i][0] = a[i][0]; m[i][1] = a[i][1]; m[i][2] = a[i][2];
        m[i][3] = -(a[i][0] * pos[0] + a[i][1] * pos[1] + a[i][2] * pos[2]);
    }
    m[3][0] = m[3][1] = m[3][2] = 0; m[3][3] = 1;
}

static bool project(const float p[3], float fovh, float w, float h, float *ox, float *oy)
{
    float x = p[0], y = p[1], z = p[2];
    float depth = x * g_view[0][0] + y * g_view[0][1] + z * g_view[0][2] + g_view[0][3];
    float rr = x * g_view[1][0] + y * g_view[1][1] + z * g_view[1][2] + g_view[1][3];
    float uu = x * g_view[2][0] + y * g_view[2][1] + z * g_view[2][2] + g_view[2][3];
    if (depth < 1.0f) return false;
    float th = tanf(fovh * 0.5f * 3.14159265358979f / 180.0f);
    float nx = rr / (depth * th);
    float ny = uu / (depth * th * (h / w));
    *ox = w * 0.5f + nx * w * 0.5f;
    *oy = h * 0.5f - ny * h * 0.5f;
    return true;
}

static void collect(void)
{
    g_ne = 0;
    uint64_t lp = LP_ADDR;
    uint64_t pc = rd_q(lp + OFF_LP_PC);
    if (!pc) return;
    uint64_t pawn = rd_q(pc + OFF_PC_PAWN);
    uint64_t mgr = rd_q(pc + OFF_PC_MGR);
    if (!pawn || !mgr) return;
    uint64_t pcls = rd_q(pawn + OFF_PAWN_CLS);
    uint64_t level = rd_q(pawn + OFF_PAWN_LEVEL);
    if (!level) return;
    uint64_t arr = rd_q(level + OFF_LEVEL_ARR);
    uint32_t cnt = rd_u(level + OFF_LEVEL_ARR + 8);
    if (!arr || cnt == 0 || cnt > 20000) return;

    uint64_t cam = mgr + OFF_CAM_CACHE;
    g_loc[0] = rd_f(cam + 0x10); g_loc[1] = rd_f(cam + 0x14); g_loc[2] = rd_f(cam + 0x18);
    g_rot[0] = rd_f(cam + 0x28); g_rot[1] = rd_f(cam + 0x2C); g_rot[2] = rd_f(cam + 0x30);
    g_fov = rd_f(cam + 0x40);
    if (!(g_fov > 1.0f && g_fov < 170.0f)) g_fov = 103.0f;
    make_view(g_loc, g_rot[0], g_rot[1], g_rot[2], g_view);

    uint64_t *objs = (uint64_t *)arr;
    for (uint32_t i = 0; i < cnt && g_ne < MAXE; i++) {
        uint64_t o = objs[i];
        if (o < 0x10000ULL) continue;
        if (rd_q(o + OFF_PAWN_CLS) != pcls) continue;
        Ent &e = g_e[g_ne];
        memset(&e, 0, sizeof(e));
        e.o = o;
        e.self = (o == pawn);
        e.p[0] = rd_f(o + OFF_PAWN_POS); e.p[1] = rd_f(o + OFF_PAWN_POS + 4); e.p[2] = rd_f(o + OFF_PAWN_POS + 8);
        float hps = rd_f(o + OFF_PAWN_HP + 4), hmax = rd_f(o + OFF_PAWN_HP + 8);
        e.hp = rd_f(o + OFF_PAWN_HP);
        e.hpmax = (hmax > 0 && hmax <= 1.5f) ? hmax * 100.0f : (hmax > 1.5f ? hmax : 100.0f);
        (void)hps;
        e.body = rd_f(o + OFF_PAWN_ARM); e.head = rd_f(o + OFF_PAWN_ARM + 4);
        uint64_t ps = rd_q(o + OFF_PAWN_PS);
        e.team = ps ? (int)rd_u(ps + OFF_PS_TEAM) : -9999;
        e.dying = (rd_b(o + OFF_PAWN_DYING) != 0) || (ps && rd_b(ps + OFF_PS_LIVE) == 4);
        uint64_t mesh = rd_q(o + OFF_PAWN_MESH);
        if (mesh) {
            uint64_t bp = rd_q(mesh + OFF_MESH_BONES);
            uint32_t bc = rd_u(mesh + OFF_MESH_BONES + 8);
            float q[7];
            for (int k = 0; k < 7; k++) q[k] = rd_f(mesh + OFF_MESH_TF + k * 4);
            if (bp && bc > 0 && bc < 400) {
                for (int si = 0; si < 17; si++) {
                    int bi = SKEL_POINTS[si];
                    if (bi >= (int)bc) continue;
                    uint64_t ad = bp + (uint64_t)bi * 0x30 + 0x10;
                    float t[3] = {rd_f(ad), rd_f(ad + 4), rd_f(ad + 8)};
                    float r[3];
                    qrot(q, t, r);
                    e.bid[e.nb] = bi;
                    e.bw[e.nb][0] = r[0] + q[4];
                    e.bw[e.nb][1] = r[1] + q[5];
                    e.bw[e.nb][2] = r[2] + q[6];
                    e.nb++;
                }
            }
        }
        g_ne++;
    }
}

static bool collect_safe(void)
{
    __try {
        collect();
        return true;
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        g_ne = 0;
        return false;
    }
}

// ---------------- 绘制（ImGui drawlist） ----------------
static inline ImU32 C(float r, float g, float b, float a = 1.0f)
{
    return ImGui::GetColorU32(ImVec4(r, g, b, a));
}

static int bidx(const Ent &e, int id)
{
    for (int i = 0; i < e.nb; i++) if (e.bid[i] == id) return i;
    return -1;
}

static void draw_all(void)
{
    ImDrawList *dl = ImGui::GetBackgroundDrawList();
    ImGuiIO &io = ImGui::GetIO();
    float cw = io.DisplaySize.x, ch = io.DisplaySize.y;
    if (cw <= 0 || ch <= 0) return;
    float vh = ch, vw = vh * (16.0f / 9.0f), ox = (cw - vw) * 0.5f;
    float rcx = cw * 0.5f, rcy = ch * 0.5f, rring = 180.0f;

    const ImU32 col_gray = C(0.71f, 0.71f, 0.71f);
    dl->AddCircle(ImVec2(rcx, rcy), rring, col_gray, 64, 1.0f);

    const ImU32 col_red = C(1.0f, 0.188f, 0.188f);
    const ImU32 col_orange = C(1.0f, 0.549f, 0.0f);
    const ImU32 col_white = C(1, 1, 1);
    const ImU32 col_dark = C(0.156f, 0.156f, 0.156f);
    const ImU32 col_bgray = C(0.604f, 0.604f, 0.604f);
    const ImU32 col_blue = C(0.0f, 0.627f, 1.0f);

    int my_team = -9999;
    for (int i = 0; i < g_ne; i++) if (g_e[i].self) { my_team = g_e[i].team; break; }

    // camera horizontal basis
    float fwx = g_view[0][0], fwy = g_view[0][1], rtx = g_view[1][0], rty = g_view[1][1];
    float fl = sqrtf(fwx * fwx + fwy * fwy); if (fl < 1e-6f) fl = 1;
    fwx /= fl; fwy /= fl;
    float rl = sqrtf(rtx * rtx + rty * rty); if (rl < 1e-6f) rl = 1;
    rtx /= rl; rty /= rl;

    for (int i = 0; i < g_ne; i++) {
        Ent &e = g_e[i];
        if (e.self) continue;
        if (e.team == my_team) continue;
        float ddx = e.p[0] - g_loc[0], ddy = e.p[1] - g_loc[1], ddz = e.p[2] - g_loc[2];
        float dist_m = sqrtf(ddx * ddx + ddy * ddy + ddz * ddz) / 100.0f;
        if (dist_m > 300.0f) continue;
        ImU32 col = e.dying ? col_orange : col_red;

        // project bones
        ImVec2 sp[17];
        bool oks[17];
        for (int b = 0; b < e.nb; b++) {
            float px, py;
            oks[b] = project(e.bw[b], g_fov, vw, vh, &px, &py);
            sp[b] = ImVec2(px + ox, py);
        }

        // head world point
        int hi6 = bidx(e, 6);
        float headw[3];
        if (hi6 >= 0) { headw[0] = e.bw[hi6][0]; headw[1] = e.bw[hi6][1]; headw[2] = e.bw[hi6][2]; }
        else { headw[0] = e.p[0]; headw[1] = e.p[1]; headw[2] = e.p[2] + 90.0f; }
        float hhx, hhy;
        bool hq = project(headw, g_fov, vw, vh, &hhx, &hhy);
        hhx += ox;
        bool in_screen = hq && hhx >= 0 && hhx < cw && hhy >= 0 && hhy < ch;

        if (!in_screen) {
            float Lh = sqrtf(ddx * ddx + ddy * ddy);
            if (Lh < 1e-3f) continue;
            float nx = (ddx * rtx + ddy * rty) / Lh;
            float ny = -(ddx * fwx + ddy * fwy) / Lh;
            float px = rcx + nx * rring, py = rcy + ny * rring;
            float ax = px + nx * 13, ay = py + ny * 13;
            float wx = -ny * 7, wy = nx * 7;
            dl->AddTriangleFilled(ImVec2(ax, ay), ImVec2(px + wx, py + wy), ImVec2(px - wx, py - wy), col);
            char buf[32]; snprintf(buf, sizeof(buf), "%d", (int)dist_m);
            ImVec2 ts = ImGui::CalcTextSize(buf);
            dl->AddText(ImVec2(px + nx * 26 - ts.x * 0.5f, py + ny * 26 - ts.y * 0.5f), col, buf);
            continue;
        }

        float qfx, qfy;
        float footw[3] = {e.p[0], e.p[1], e.p[2] - 90.0f};
        if (!project(footw, g_fov, vw, vh, &qfx, &qfy)) continue;
        qfx += ox;
        float fx = qfx, fy = qfy, hx = hhx, hy = hhy;
        float cx = (fx + hx) * 0.5f;
        float h = fy - hy;
        float hw = (h < 0 ? -h : h) * 0.16f; if (hw < 8.0f) hw = 8.0f;
        float x0 = cx - hw, x1 = cx + hw;
        float y0 = hy < fy ? hy : fy, y1 = hy < fy ? fy : hy;
        if (x1 < 0 || x0 > cw || y1 < 0 || y0 > ch) continue;

        // ray
        ImVec2 hd = (hi6 >= 0 && oks[hi6]) ? sp[hi6] : ImVec2(cx, y0);
        dl->AddLine(ImVec2(cw * 0.5f, 0.0f), hd, col, 1.0f);

        // bracket box
        float cc = (x1 - x0) * 0.30f;
        float c2 = (y1 - y0) * 0.12f;
        if (c2 < cc) cc = c2;
        if (cc < 6.0f) cc = 6.0f;
        if (cc > 18.0f) cc = 18.0f;
        dl->AddLine(ImVec2(x0 + cc, y0), ImVec2(x0, y0), col, 2.0f);
        dl->AddLine(ImVec2(x0, y0), ImVec2(x0, y0 + cc), col, 2.0f);
        dl->AddLine(ImVec2(x1 - cc, y0), ImVec2(x1, y0), col, 2.0f);
        dl->AddLine(ImVec2(x1, y0), ImVec2(x1, y0 + cc), col, 2.0f);
        dl->AddLine(ImVec2(x0, y1 - cc), ImVec2(x0, y1), col, 2.0f);
        dl->AddLine(ImVec2(x0, y1), ImVec2(x0 + cc, y1), col, 2.0f);
        dl->AddLine(ImVec2(x1, y1 - cc), ImVec2(x1, y1), col, 2.0f);
        dl->AddLine(ImVec2(x1 - cc, y1), ImVec2(x1, y1), col, 2.0f);
        float mx_ = (x0 + x1) * 0.5f, my_ = (y0 + y1) * 0.5f, tt = 5.0f;
        dl->AddLine(ImVec2(mx_ - tt, y0), ImVec2(mx_ + tt, y0), col, 2.0f);
        dl->AddLine(ImVec2(mx_ - tt, y1), ImVec2(mx_ + tt, y1), col, 2.0f);
        dl->AddLine(ImVec2(x0, my_ - tt), ImVec2(x0, my_ + tt), col, 2.0f);
        dl->AddLine(ImVec2(x1, my_ - tt), ImVec2(x1, my_ + tt), col, 2.0f);

        // distance text
        char dbuf[32]; snprintf(dbuf, sizeof(dbuf), "%dm", (int)dist_m);
        ImVec2 dts = ImGui::CalcTextSize(dbuf);
        dl->AddText(ImVec2(cx - dts.x * 0.5f, y0 - 47.0f), col, dbuf);

        // hp / armor bars
        if (e.hpmax > 0.0f) {
            float ratio = e.hp / e.hpmax;
            if (ratio < 0) ratio = 0; if (ratio > 1) ratio = 1;
            ImU32 hc = ratio >= 0.7f ? C(0.0f, 1.0f, 0.0f) : (ratio >= 0.3f ? C(1.0f, 0.83f, 0.0f) : C(1.0f, 0.188f, 0.188f));
            float bw = 80.0f, bx = cx - bw * 0.5f, by = y0 - 38.0f;
            dl->AddRectFilled(ImVec2(bx, by), ImVec2(bx + bw, by + 6), col_dark);
            dl->AddRect(ImVec2(bx, by), ImVec2(bx + bw, by + 6), col_bgray);
            if (ratio > 0) dl->AddRectFilled(ImVec2(bx, by), ImVec2(bx + bw * ratio, by + 6), hc);
            char hb[32]; snprintf(hb, sizeof(hb), "HP-%d", (int)(e.hp + 0.5f));
            dl->AddText(ImVec2(bx + bw + 4, by), hc, hb);
            float ay = by + 8.0f;
            float ar = e.body / 100.0f; if (ar < 0) ar = 0; if (ar > 1) ar = 1;
            dl->AddRectFilled(ImVec2(bx, ay), ImVec2(bx + bw, ay + 5), col_dark);
            dl->AddRect(ImVec2(bx, ay), ImVec2(bx + bw, ay + 5), col_bgray);
            if (ar > 0) dl->AddRectFilled(ImVec2(bx, ay), ImVec2(bx + bw * ar, ay + 5), col_blue);
            char ab[32]; snprintf(ab, sizeof(ab), "ARM-%d", (int)e.body);
            dl->AddText(ImVec2(bx + bw + 4, ay), col_blue, ab);
        }

        // skeleton polyline (DFS)
        if (e.nb >= 2) {
            ImVec2 pts[80]; int np = 0;
            bool used[17] = {0};
            // simple stack-free recursion via lambda-like helper is awkward in C++; do iterative
            struct Stack { int idx; int parent; int child; } st[32];
            int spn = 0;
            int start = -1;
            for (int b = 0; b < e.nb; b++) if (e.bid[b] == 6) { start = b; break; }
            if (start < 0) start = 0;
            // adjacency by bone id
            int adj[17][4]; int adjn[17];
            memset(adjn, 0, sizeof(adjn));
            for (int l = 0; l < 16; l++) {
                int a = bidx(e, SKEL_LINKS[l][0]), b = bidx(e, SKEL_LINKS[l][1]);
                if (a < 0 || b < 0) continue;
                if (adjn[a] < 4) adj[a][adjn[a]++] = b;
                if (adjn[b] < 4) adj[b][adjn[b]++] = a;
            }
            // iterative DFS
            int stack[32], parent[32], nextc[32];
            int top = 0;
            stack[0] = start; parent[0] = -1; nextc[0] = 0; top = 1;
            if (oks[start]) { pts[np++] = sp[start]; }
            while (top > 0 && np < 78) {
                int u = stack[top - 1];
                if (nextc[top - 1] < adjn[u]) {
                    int v = adj[u][nextc[top - 1]++];
                    if (v == parent[top - 1]) continue;
                    if (oks[v]) { pts[np++] = sp[v]; }
                    stack[top] = v; parent[top] = u; nextc[top] = 0; top++;
                    if (top > 30) break;
                } else {
                    top--;
                    if (top > 0 && oks[u] && np < 78) { pts[np++] = sp[u]; }
                }
            }
            if (np >= 2) dl->AddPolyline(pts, np, col_white, ImDrawFlags_None, 1.0f);
        }
    }
}

// ---------------- Present hook ----------------
typedef HRESULT(__stdcall *Present_t)(IDXGISwapChain *, UINT, UINT);
static Present_t g_present = nullptr;
static ID3D11Device *g_dev = nullptr;
static ID3D11DeviceContext *g_ctx = nullptr;
static ID3D11RenderTargetView *g_rtv = nullptr;
static HWND g_hwnd = nullptr;
static HMODULE g_self = nullptr;
static bool g_imgui = false;
static volatile LONG g_busy = 0;

static void init_imgui(IDXGISwapChain *sc)
{
    if (g_imgui) return;
    if (FAILED(sc->GetDevice(__uuidof(ID3D11Device), (void **)&g_dev)) || !g_dev) return;
    g_dev->GetImmediateContext(&g_ctx);
    ID3D11Texture2D *back = nullptr;
    if (FAILED(sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void **)&back)) || !back) return;
    g_dev->CreateRenderTargetView(back, nullptr, &g_rtv);
    back->Release();
    DXGI_SWAP_CHAIN_DESC sd;
    if (FAILED(sc->GetDesc(&sd))) return;
    g_hwnd = sd.OutputWindow;

    IMGUI_CHECKVERSION();
    ImGui::CreateContext();
    ImGuiIO &io = ImGui::GetIO();
    io.IniFilename = nullptr;
    ImFont *f = io.Fonts->AddFontFromFileTTF("C:\\Windows\\Fonts\\msyh.ttc", 16.0f, nullptr,
                                             io.Fonts->GetGlyphRangesChineseSimplifiedCommon());
    if (!f) io.Fonts->AddFontDefault();
    ImGui_ImplWin32_Init(g_hwnd);
    ImGui_ImplDX11_Init(g_dev, g_ctx);
    g_imgui = true;
}

static HRESULT __stdcall hkPresent(IDXGISwapChain *sc, UINT sync, UINT flags)
{
    static int first = 1;
    if (first) { first = 0; LogLine("hkPresent first call\r\n"); }
    uintptr_t dc_v = (uintptr_t)(*(void **)&D3DCompile);
    bool have_dc = dc_v > 0x100000000ULL;   /* 未解析的 IAT 里留的是 RVA（小数值），不是地址 */
    if (!have_dc) {
        static int logged = 0;
        if (!logged) { logged = 1; LogLine("D3DCompile unresolved -> imgui disabled\r\n"); }
    }
    if (have_dc && InterlockedExchange(&g_busy, 1) == 0) {
        if (!g_imgui) init_imgui(sc);
        if (g_imgui) {
            ImGui_ImplDX11_NewFrame();
            ImGui_ImplWin32_NewFrame();
            ImGui::NewFrame();
            if (collect_safe()) draw_all();
            ImGui::Render();
            g_ctx->OMSetRenderTargets(1, &g_rtv, nullptr);
            ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
        }
        InterlockedExchange(&g_busy, 0);
    }
    return g_present(sc, sync, flags);
}

// ---------------- init thread ----------------
static DWORD WINAPI init_thread(LPVOID)
{
    WNDCLASSEXA wc = {0};
    wc.cbSize = sizeof(wc);
    wc.lpfnWndProc = DefWindowProcA;
    wc.hInstance = g_self;
    wc.lpszClassName = "esp_hpjy_dummy";
    RegisterClassExA(&wc);
    HWND hwnd = CreateWindowExA(0, "esp_hpjy_dummy", "", WS_OVERLAPPEDWINDOW, 0, 0, 4, 4,
                                nullptr, nullptr, g_self, nullptr);
    if (!hwnd) return 0;

    DXGI_SWAP_CHAIN_DESC sd = {0};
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
    HRESULT hr = D3D11CreateDeviceAndSwapChain(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, 0, nullptr, 0,
                                               D3D11_SDK_VERSION, &sd, &dsc, &dev, &fl, &ctx);
    if (FAILED(hr) || !dsc) {
        char b[128]; char *q = ap_s(b, "dummy swapchain failed hr=0x");
        q = ap_hex(q, (unsigned)(unsigned long long)hr); q = ap_s(q, "\r\n"); *q = 0; LogLine(b);
        if (hwnd) DestroyWindow(hwnd);
        return 0;
    }
    void **vt = *(void ***)dsc;
    g_present = (Present_t)vt[8];
    DWORD old = 0;
    if (VirtualProtect(&vt[8], sizeof(void *), PAGE_READWRITE, &old)) {
        vt[8] = (void *)hkPresent;
        VirtualProtect(&vt[8], sizeof(void *), old, &old);
    }
    {
        char b[160]; char *q = ap_s(b, "hook installed vt=0x");
        q = ap_hex(q, (unsigned long long)(uintptr_t)vt);
        q = ap_s(q, " present_orig=0x");
        q = ap_hex(q, (unsigned long long)(uintptr_t)g_present);
        q = ap_s(q, "\r\n"); *q = 0;
        LogLine(b);
    }
    ctx->Release();
    dev->Release();
    dsc->Release();
    DestroyWindow(hwnd);
    UnregisterClassA("esp_hpjy_dummy", g_self);
    return 0;
}

BOOL APIENTRY DllMain(HMODULE mod, DWORD reason, LPVOID)
{
    if (reason == DLL_PROCESS_ATTACH) {
        g_self = mod;
        DisableThreadLibraryCalls(mod);
        LogLine("DllMain enter (attach)\r\n");
    }
    LogLine("DllMain leave (before return)\r\n");
    return TRUE;
}

/* 手动映射入口：由线程劫持的 stub 在 DllMain 之后调用（同一线程内完成 hook 安装） */
extern "C" __declspec(dllexport) void EspStart(void)
{
    static volatile LONG started = 0;
    if (InterlockedCompareExchange(&started, 1, 0) != 0) return;
    LogLine("EspStart enter\r\n");
#ifdef ESP_STAGE_NOINIT
    LogLine("stage: noinit (skip init_thread)\r\n");
#else
    init_thread(nullptr);
#endif
    LogLine("EspStart done\r\n");
}
