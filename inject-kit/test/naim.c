/*
 * naim.c -- 手雷自动抬角代理（C 版，高频率平滑瞄准）
 *
 * 与 PowerShell 版的分工：
 *   PowerShell 负责：选目标、算目标仰角、写 sc_target.txt
 *   本程序负责：读推送的实时视角、闭环驱动鼠标、检测热键
 *
 * 输入文件：
 *   C:\ProgramData\sc_ang.bin     驱动推送 24 字节 [nonce][pitch][yaw][camX][camY][camZ]
 *   C:\ProgramData\sc_target.txt  目标 pitch（一行浮点数，PowerShell 写入）
 *
 * 热键：Shift + 鼠标左键 按住时开始调整，松开停止
 *
 * 编译：
 *   cl /nologo /O2 /utf-8 naim.c user32.lib winmm.lib
 */

#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <time.h>

#define ANG_FILE    "C:\\ProgramData\\sc_ang.bin"
#define TGT_FILE    "C:\\ProgramData\\sc_target.txt"
#define STATUS_FILE "C:\\ProgramData\\naim_status.txt"

#define VK_SHIFT_   0x10
#define VK_LBUTTON_ 0x01

/* 可调参数（可由 sc_target.txt 第二、三行覆盖） */
static double g_pxPerDeg   = 18.2;   /* 每度对应像素 */
static double g_maxStepPx  = 30.0;   /* 单次注入最大像素（受反馈频率限制） */
static int    g_sleepUs    = 800;    /* 每次循环休眠微秒 */

typedef struct {
    unsigned int nonce;
    float pitch;
    float yaw;
    float cam[3];
    int   valid;
    int   lastPx;
} ANG;

static int ReadAng(ANG* a)
{
    HANDLE h;
    DWORD  got = 0;
    BYTE   buf[24];

    a->valid = 0;
    h = CreateFileA(ANG_FILE, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE,
                    NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h == INVALID_HANDLE_VALUE) return 0;
    if (!ReadFile(h, buf, 24, &got, NULL) || got < 12) {
        CloseHandle(h);
        return 0;
    }
    CloseHandle(h);

    memcpy(&a->nonce, buf + 0, 4);
    memcpy(&a->pitch, buf + 4, 4);
    memcpy(&a->yaw,   buf + 8, 4);
    if (got >= 24) {
        memcpy(a->cam, buf + 12, 12);
    } else {
        a->cam[0] = a->cam[1] = a->cam[2] = 0.0f;
    }
    a->valid = 1;
    return 1;
}

/* 读目标 pitch；返回 1 表示有效 */
static int ReadTarget(double* pitch, double* pxPerDeg, double* maxStep)
{
    FILE* f;
    double v;

    f = fopen(TGT_FILE, "r");
    if (!f) return 0;
    if (fscanf(f, "%lf", &v) != 1) { fclose(f); return 0; }
    *pitch = v;
    if (fscanf(f, "%lf", pxPerDeg) == 1) { /* 可选第二行 */ } else { *pxPerDeg = -1; }
    if (fscanf(f, "%lf", maxStep) == 1) { /* 可选第三行 */ } else { *maxStep = -1; }
    fclose(f);
    return 1;
}

static void WriteStatus(const char* msg, double pitch, double target)
{
    FILE* f = fopen(STATUS_FILE, "w");
    if (!f) return;
    fprintf(f, "%s pitch=%.2f target=%.2f ppd=%.1f\n", msg, pitch, target, g_pxPerDeg);
    fclose(f);
}

static void MoveMouse(int dy)
{
    INPUT in;
    ZeroMemory(&in, sizeof(in));
    in.type = INPUT_MOUSE;
    in.mi.dx = 0;
    in.mi.dy = dy;
    in.mi.dwFlags = MOUSEEVENTF_MOVE;
    SendInput(1, &in, sizeof(INPUT));
}

int main(int argc, char** argv)
{
    ANG a;
    double lastPitch = 0.0;
    int haveLast = 0;
    int active = 0;
    int iter = 0;
    int showStat = 1;
    unsigned int lastNonce = 0;

    if (argc > 1) g_pxPerDeg = atof(argv[1]);
    if (argc > 2) g_maxStepPx = atof(argv[2]);

    timeBeginPeriod(1);

    printf("naim: 高频率手雷抬角代理\n");
    printf("  视角文件: %s\n", ANG_FILE);
    printf("  目标文件: %s\n", TGT_FILE);
    printf("  初始灵敏度: %.1f px/deg   单步上限: %.1f px\n", g_pxPerDeg, g_maxStepPx);
    printf("  按住 Shift+左键 开始调整，松开停止。Ctrl+C 退出。\n\n");

    while (1) {
        int shift = (GetAsyncKeyState(VK_SHIFT_) & 0x8000) != 0;
        int lmb   = (GetAsyncKeyState(VK_LBUTTON_) & 0x8000) != 0;

        if (!(shift && lmb)) {
            if (active) {
                active = 0;
                WriteStatus("RELEASE", lastPitch, 0.0);
                if (showStat) printf("  松开\n");
            }
            haveLast = 0;
            Sleep(10);
            continue;
        }

        if (!ReadAng(&a)) { Sleep(2); continue; }

        /* 关键：只在推送数据更新时才动作一次
         * 驱动推送约 63Hz，而本循环跑 300~500Hz
         * 不门控的话会用同一份旧数据重复注入，导致严重过冲 */
        if (a.nonce == lastNonce) {
            Sleep(0);
            continue;
        }
        lastNonce = a.nonce;

        {
            double target = 0.0, ppdOpt = -1.0, stepOpt = -1.0;
            double diff, px;
            int pxInt;

            if (!ReadTarget(&target, &ppdOpt, &stepOpt)) {
                if (active) { active = 0; WriteStatus("NO_TARGET", a.pitch, 0.0); }
                Sleep(10);
                continue;
            }
            if (ppdOpt > 0.1 && ppdOpt < 500.0)  g_pxPerDeg  = ppdOpt;
            if (stepOpt > 0.5 && stepOpt < 200.0) g_maxStepPx = stepOpt;

            if (!active) {
                active = 1;
                iter = 0;
                WriteStatus("ACTIVE", a.pitch, target);
                printf("  按住，目标 %.2f°  当前 %.2f°\n", target, a.pitch);
            }

            diff = target - (double)a.pitch;

            /* 灵敏度自标定：用上一轮的 (注入量, 实际变化) 修正 */
            if (haveLast) {
                double dp = (double)a.pitch - lastPitch;
                if (fabs(dp) > 0.02 && fabs(dp) < 60.0) {
                    double est = fabs((double)a.lastPx) / fabs(dp);
                    if (est > 1.0 && est < 500.0) {
                        g_pxPerDeg = g_pxPerDeg * 0.88 + est * 0.12;
                    }
                }
            }

            if (fabs(diff) <= 0.15) {
                /* 已到位，不做注入，但继续采样 */
                lastPitch = a.pitch;
                haveLast = 1;
                a.lastPx = 0;
                if ((iter++ % 60) == 0) WriteStatus("ON_TARGET", a.pitch, target);
                Sleep(1);
                continue;
            }

            px = diff * g_pxPerDeg;
            if (px >  g_maxStepPx) px =  g_maxStepPx;
            if (px < -g_maxStepPx) px = -g_maxStepPx;
            pxInt = (int)(px >= 0 ? (px + 0.5) : (px - 0.5));
            if (pxInt == 0) pxInt = (diff > 0) ? 1 : -1;

            MoveMouse(pxInt);

            lastPitch = a.pitch;
            haveLast = 1;
            a.lastPx = pxInt;

            if ((iter++ % 40) == 0) {
                WriteStatus("MOVING", a.pitch, target);
                printf("  pitch=%.2f target=%.2f diff=%.2f px=%d ppd=%.1f\n",
                       a.pitch, target, diff, pxInt, g_pxPerDeg);
            }
        }

        Sleep(0);   /* 让出 CPU，等待下一个 nonce */
    }

    timeEndPeriod(1);
    return 0;
}
