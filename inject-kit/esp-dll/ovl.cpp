// ovl.cpp -- D3D11 transparent overlay reading a kernel-published shared memory feed
//
// build: build-ovl.cmd
// run:   start before/after the game, it follows the Apex window
//
// shared memory layout must match SHM/SHM_ENT in inject-kit/test/mdump.c
//
//   +0x00 LONG  Seq         odd = writing, read twice to detect tearing
//   +0x04 ULONG Magic       'MDSH'
//   +0x08 ULONG Version
//   +0x0C ULONG Count
//   +0x10 float Cam[3]
//   +0x1C float Ang[3]      [0]=pitch [1]=yaw
//   +0x28 float Pos[3]      local player origin
//   +0x38 U64   LocalInst
//   +0x40 U64   Tick
//   +0x48 ULONG Ok
//   +0x50 ENT[]             each 32 bytes: U64 inst, float x,y,z, int hp, int team

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <d3d11.h>
#include <d3d11_1.h>
#include <dxgi1_2.h>
#include <dcomp.h>
#include <d3dcompiler.h>
#include <stdio.h>
#include <math.h>

#pragma comment(lib, "d3d11.lib")
#pragma comment(lib, "dxgi.lib")
#pragma comment(lib, "dcomp.lib")
#pragma comment(lib, "d3dcompiler.lib")

#define SHM_NAME  L"mdump_shmV1"
#define SHM_MAGIC 0x4853444DUL
#define SHM_MAXENT 64

#pragma pack(push, 8)
struct SHM_ENT {
    unsigned long long Inst;
    float X, Y, Z;
    int   Hp;
    int   Team;
    unsigned long Pad;
};
struct SHM_HDR {
    volatile LONG Seq;
    unsigned long Magic;
    unsigned long Version;
    unsigned long Count;
    float Cam[3];
    float Ang[3];
    float Pos[3];
    unsigned long Pad0;
    unsigned long long LocalInst;
    unsigned long long Tick;
    unsigned long Ok;
    unsigned long Pad1;
    SHM_ENT Ent[SHM_MAXENT];
};
#pragma pack(pop)

struct Vtx {
    float x, y;      // NDC
    float r, g, b, a;
};

static const char* g_hlsl =
"struct VS_IN { float2 p : POSITION; float4 c : COLOR; };\n"
"struct PS_IN { float4 p : SV_POSITION; float4 c : COLOR; };\n"
"PS_IN VS(VS_IN i) { PS_IN o; o.p = float4(i.p, 0, 1); o.c = i.c; return o; }\n"
"float4 PS(PS_IN i) : SV_TARGET { return i.c; }\n";

static ID3D11Device*           g_dev = nullptr;
static ID3D11DeviceContext*    g_ctx = nullptr;
static IDXGISwapChain1*        g_sc = nullptr;
static IDCompositionDevice*    g_dcomp = nullptr;
static IDCompositionTarget*    g_dtarget = nullptr;
static IDCompositionVisual*    g_dvisual = nullptr;
static ID3D11RenderTargetView* g_rtv = nullptr;
static ID3D11VertexShader*     g_vs = nullptr;
static ID3D11PixelShader*      g_ps = nullptr;
static ID3D11InputLayout*      g_il = nullptr;
static ID3D11Buffer*           g_vb = nullptr;

static HWND    g_hwnd = nullptr;
static HWND    g_game = nullptr;
static int     g_w = 0, g_h = 0;
static HANDLE  g_map = nullptr;
static SHM_HDR* g_shm = nullptr;

static float   g_fovH = 90.0f;
static float   g_maxDist = 400.0f;
static bool    g_showHp = true;
static bool    g_verbose = false;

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

// ---------------- shared memory ----------------
static bool ShmOpen()
{
    if (g_shm) return true;
    g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, SHM_NAME);
    if (!g_map) return false;
    g_shm = (SHM_HDR*)MapViewOfFile(g_map, FILE_MAP_READ, 0, 0, sizeof(SHM_HDR));
    if (!g_shm) { CloseHandle(g_map); g_map = nullptr; return false; }
    Log("shm mapped at %p magic=0x%X", g_shm, g_shm->Magic);
    return true;
}

struct Snapshot {
    LONG seq;
    unsigned long count, ok;
    float cam[3], ang[3];
    SHM_ENT ent[SHM_MAXENT];
};

static bool ShmRead(Snapshot& s)
{
    if (!g_shm) return false;
    for (int tries = 0; tries < 4; tries++) {
        LONG a = g_shm->Seq;
        if (a & 1) { Sleep(0); continue; }
        s.seq = a;
        s.count = g_shm->Count;
        s.ok = g_shm->Ok;
        memcpy(s.cam, g_shm->Cam, sizeof(s.cam));
        memcpy(s.ang, g_shm->Ang, sizeof(s.ang));
        if (s.count > SHM_MAXENT) s.count = SHM_MAXENT;
        memcpy(s.ent, g_shm->Ent, sizeof(SHM_ENT) * s.count);
        LONG b = g_shm->Seq;
        if (a == b) return true;
    }
    return false;
}

// ---------------- d3d ----------------
static bool InitD3D()
{
    UINT flags = D3D11_CREATE_DEVICE_BGRA_SUPPORT;
    D3D_FEATURE_LEVEL fl;
    HRESULT hr = D3D11CreateDevice(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, flags,
                                   nullptr, 0, D3D11_SDK_VERSION,
                                   &g_dev, &fl, &g_ctx);
    if (FAILED(hr)) { Log("D3D11CreateDevice 0x%X", hr); return false; }

    IDXGIDevice* dxgiDev = nullptr;
    g_dev->QueryInterface(__uuidof(IDXGIDevice), (void**)&dxgiDev);
    IDXGIAdapter* ad = nullptr; dxgiDev->GetAdapter(&ad);
    IDXGIFactory2* fac = nullptr; ad->GetParent(__uuidof(IDXGIFactory2), (void**)&fac);

    DXGI_SWAP_CHAIN_DESC1 sd = {};
    sd.Width = g_w; sd.Height = g_h;
    sd.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
    sd.SampleDesc.Count = 1;
    sd.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
    sd.BufferCount = 2;
    sd.SwapEffect = DXGI_SWAP_EFFECT_FLIP_SEQUENTIAL;
    sd.AlphaMode = DXGI_ALPHA_MODE_PREMULTIPLIED;

    hr = fac->CreateSwapChainForComposition(g_dev, &sd, nullptr, &g_sc);
    if (FAILED(hr)) { Log("CreateSwapChainForComposition 0x%X", hr); return false; }

    hr = DCompositionCreateDevice(dxgiDev, __uuidof(IDCompositionDevice), (void**)&g_dcomp);
    if (FAILED(hr)) { Log("DCompositionCreateDevice 0x%X", hr); return false; }
    g_dcomp->CreateTargetForHwnd(g_hwnd, TRUE, &g_dtarget);
    g_dcomp->CreateVisual(&g_dvisual);
    g_dvisual->SetContent(g_sc);
    g_dtarget->SetRoot(g_dvisual);
    g_dcomp->Commit();

    fac->Release(); ad->Release(); dxgiDev->Release();

    ID3D11Texture2D* back = nullptr;
    g_sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&back);
    g_dev->CreateRenderTargetView(back, nullptr, &g_rtv);
    back->Release();

    ID3DBlob *vsb = nullptr, *psb = nullptr, *err = nullptr;
    if (FAILED(D3DCompile(g_hlsl, strlen(g_hlsl), nullptr, nullptr, nullptr, "VS", "vs_4_0", 0, 0, &vsb, &err))) {
        Log("VS compile failed: %s", err ? (char*)err->GetBufferPointer() : "?");
        return false;
    }
    if (FAILED(D3DCompile(g_hlsl, strlen(g_hlsl), nullptr, nullptr, nullptr, "PS", "ps_4_0", 0, 0, &psb, &err))) {
        Log("PS compile failed: %s", err ? (char*)err->GetBufferPointer() : "?");
        return false;
    }
    g_dev->CreateVertexShader(vsb->GetBufferPointer(), vsb->GetBufferSize(), nullptr, &g_vs);
    g_dev->CreatePixelShader(psb->GetBufferPointer(), psb->GetBufferSize(), nullptr, &g_ps);

    D3D11_INPUT_ELEMENT_DESC ied[] = {
        { "POSITION", 0, DXGI_FORMAT_R32G32_FLOAT,       0, 0,  D3D11_INPUT_PER_VERTEX_DATA, 0 },
        { "COLOR",    0, DXGI_FORMAT_R32G32B32A32_FLOAT, 0, 8,  D3D11_INPUT_PER_VERTEX_DATA, 0 },
    };
    g_dev->CreateInputLayout(ied, 2, vsb->GetBufferPointer(), vsb->GetBufferSize(), &g_il);

    D3D11_BUFFER_DESC bd = {};
    bd.Usage = D3D11_USAGE_DYNAMIC;
    bd.ByteWidth = sizeof(Vtx) * 65536;
    bd.BindFlags = D3D11_BIND_VERTEX_BUFFER;
    bd.CPUAccessFlags = D3D11_CPU_ACCESS_WRITE;
    g_dev->CreateBuffer(&bd, nullptr, &g_vb);

    vsb->Release(); psb->Release();
    Log("d3d ready %dx%d", g_w, g_h);
    return true;
}

static void Resize(int w, int h)
{
    if (!g_sc || w == g_w && h == g_h) return;
    g_w = w; g_h = h;
    if (g_rtv) { g_rtv->Release(); g_rtv = nullptr; }
    g_ctx->Flush();
    g_sc->ResizeBuffers(0, w, h, DXGI_FORMAT_UNKNOWN, 0);
    ID3D11Texture2D* back = nullptr;
    g_sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&back);
    if (back) { g_dev->CreateRenderTargetView(back, nullptr, &g_rtv); back->Release(); }
}

// ---------------- draw helpers ----------------
static Vtx* g_vp = nullptr;
static int   g_vn = 0;

static void PushQuad(float x0, float y0, float x1, float y1, float r, float g, float b)
{
    // pixel coords -> NDC
    float nx0 =  x0 / g_w * 2.0f - 1.0f;
    float nx1 =  x1 / g_w * 2.0f - 1.0f;
    float ny0 = 1.0f - y0 / g_h * 2.0f;
    float ny1 = 1.0f - y1 / g_h * 2.0f;
    Vtx v[4] = {
        { nx0, ny0, r, g, b, 1 }, { nx1, ny0, r, g, b, 1 },
        { nx1, ny1, r, g, b, 1 }, { nx0, ny1, r, g, b, 1 },
    };
    Vtx tri[6] = { v[0], v[1], v[2], v[0], v[2], v[3] };
    if (!g_vp || g_vn + 6 > 65536) return;
    memcpy(g_vp + g_vn, tri, sizeof(tri));
    g_vn += 6;
}

static void DrawBox(float x0, float y0, float x1, float y1, float r, float g, float b, float th)
{
    PushQuad(x0, y0, x1, y0 + th, r, g, b);            // top
    PushQuad(x0, y1 - th, x1, y1, r, g, b);            // bottom
    PushQuad(x0, y0, x0 + th, y1, r, g, b);            // left
    PushQuad(x1 - th, y0, x1, y1, r, g, b);            // right
}

// ---------------- frame ----------------
static void Render()
{
    if (!g_rtv) return;

    float clear[4] = {0, 0, 0, 0};
    g_ctx->ClearRenderTargetView(g_rtv, clear);

    Snapshot s;
    bool have = ShmRead(s);

    if (have && s.ok && s.count) {
        D3D11_MAPPED_SUBRESOURCE ms;
        if (SUCCEEDED(g_ctx->Map(g_vb, 0, D3D11_MAP_WRITE_DISCARD, 0, &ms))) {
            g_vp = (Vtx*)ms.pData;
            g_vn = 0;

            float fovRad = g_fovH * 3.14159265f / 180.0f;
            float fx = (g_w / 2.0f) / tanf(fovRad / 2.0f);
            float fovV = 2.0f * atanf(tanf(fovRad / 2.0f) * ((float)g_h / (float)g_w));
            float fy = (g_h / 2.0f) / tanf(fovV / 2.0f);

            for (unsigned i = 0; i < s.count; i++) {
                const SHM_ENT& e = s.ent[i];
                if (e.Hp <= 0 || e.Hp > 300) continue;
                if (e.Team < 1 || e.Team > 60) continue;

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
                if (t > 1) t = 1;
                float r = t, g = 1.0f - t * 0.5f, b = 0.2f;
                DrawBox(x0, y0, x0 + boxW, y0 + boxH, r, g, b, 2.0f);

                if (g_showHp) {
                    float hpH = boxH * (e.Hp > 100 ? 1.0f : e.Hp / 100.0f);
                    float hpR = e.Hp > 40 ? 0.2f : 1.0f, hpG = e.Hp > 40 ? 1.0f : 0.2f;
                    PushQuad(x0 - 6, y0 + boxH - hpH, x0 - 3, y0 + boxH, hpR, hpG, 0.2f);
                }
            }

            g_ctx->Unmap(g_vb, 0);
            g_vp = nullptr;
        }
    }

    if (g_vn > 0) {
        UINT stride = sizeof(Vtx), off = 0;
        g_ctx->IASetInputLayout(g_il);
        g_ctx->IASetVertexBuffers(0, 1, &g_vb, &stride, &off);
        g_ctx->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
        g_ctx->VSSetShader(g_vs, nullptr, 0);
        g_ctx->PSSetShader(g_ps, nullptr, 0);
        g_ctx->OMSetRenderTargets(1, &g_rtv, nullptr);
        D3D11_VIEWPORT vp = { 0, 0, (float)g_w, (float)g_h, 0, 1 };
        g_ctx->RSSetViewports(1, &vp);
        g_ctx->Draw(g_vn, 0);
    } else {
        g_ctx->OMSetRenderTargets(1, &g_rtv, nullptr);
    }

    g_sc->Present(0, 0);
    g_vn = 0;
}

// ---------------- window ----------------
static BOOL CALLBACK EnumProc(HWND h, LPARAM lp)
{
    DWORD pid = 0;
    GetWindowThreadProcessId(h, &pid);
    if (!pid) return TRUE;
    HANDLE p = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
    if (!p) return TRUE;
    char name[MAX_PATH] = {0};
    DWORD n = MAX_PATH;
    BOOL ok = QueryFullProcessImageNameA(p, 0, name, &n);
    CloseHandle(p);
    if (ok && strstr(name, "r5apex")) {
        if (IsWindowVisible(h) && GetWindow(h, GW_OWNER) == nullptr) {
            *(HWND*)lp = h;
            return FALSE;
        }
    }
    return TRUE;
}

static HWND FindGame()
{
    HWND h = nullptr;
    EnumWindows(EnumProc, (LPARAM)&h);
    return h;
}

static void SyncToGame()
{
    if (!g_game || !IsWindow(g_game) || !IsWindowVisible(g_game)) {
        g_game = FindGame();
        if (!g_game) return;
    }
    RECT r;
    if (!GetClientRect(g_game, &r)) return;
    POINT tl = { 0, 0 };
    ClientToScreen(g_game, &tl);
    int w = r.right - r.left, h = r.bottom - r.top;
    if (w <= 0 || h <= 0) return;

    SetWindowPos(g_hwnd, HWND_TOPMOST, tl.x, tl.y, w, h,
                 SWP_NOACTIVATE | SWP_SHOWWINDOW);
    if (w != g_w || h != g_h) Resize(w, h);
}

int main(int argc, char** argv)
{
    DeleteFileA("C:\\ProgramData\\ovl_log.txt");

    for (int i = 1; i < argc; i++) {
        if (!_stricmp(argv[i], "-fov") && i + 1 < argc) g_fovH = (float)atof(argv[++i]);
        else if (!_stricmp(argv[i], "-max") && i + 1 < argc) g_maxDist = (float)atof(argv[++i]);
        else if (!_stricmp(argv[i], "-v")) g_verbose = true;
    }

    WNDCLASSEXA wc = { sizeof(wc) };
    wc.lpfnWndProc = DefWindowProcA;
    wc.hInstance = GetModuleHandleA(nullptr);
    wc.lpszClassName = "mdump_ovl";
    RegisterClassExA(&wc);

    g_w = GetSystemMetrics(SM_CXSCREEN);
    g_h = GetSystemMetrics(SM_CYSCREEN);

    g_hwnd = CreateWindowExA(
        WS_EX_TOPMOST | WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE | WS_EX_NOREDIRECTIONBITMAP,
        "mdump_ovl", "", WS_POPUP,
        0, 0, g_w, g_h, nullptr, nullptr, wc.hInstance, nullptr);
    if (!g_hwnd) { Log("CreateWindow failed %lu", GetLastError()); return 1; }
    ShowWindow(g_hwnd, SW_SHOWNA);

    if (!InitD3D()) return 1;
    if (!ShmOpen()) Log("shm not available yet, will retry");

    Log("overlay up  fov=%.1f max=%.0fm", g_fovH, g_maxDist);

    MSG msg;
    while (true) {
        while (PeekMessageA(&msg, nullptr, 0, 0, PM_REMOVE)) {
            if (msg.message == WM_QUIT) return 0;
            TranslateMessage(&msg); DispatchMessageA(&msg);
        }
        if (GetAsyncKeyState(VK_END) & 0x8000) break;      // END to quit
        if (!g_shm) ShmOpen();
        SyncToGame();
        Render();
    }
    Log("exit");
    return 0;
}
