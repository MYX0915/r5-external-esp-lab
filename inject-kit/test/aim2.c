/*
 * aim2.c -- 双轴自瞄代理（C 版，高频平滑）
 *
 * 与 PowerShell 侧的分工：
 *   PowerShell 负责：选目标、算目标 pitch/yaw、写 sc_aim.txt
 *   本程序负责：读推送的实时视角、闭环双轴注入鼠标、检测热键
 *
 * 输入文件：
 *   C:\ProgramData\sc_ang.bin   驱动推送 24 字节 [nonce][pitch][yaw][camX][camY][camZ]
 *   C:\ProgramData\sc_aim.txt   目标角度，格式见下
 *
 * sc_aim.txt 格式（空格或换行分隔均可）：
 *   第1行  目标 pitch（度，Apex 约定负=向上）
 *   第2行  目标 yaw（度，-180~180）
 *   第3行  灵敏度 px/deg（可选，<=0 或缺失表示沿用默认/自标定）
 *   第4行  单步上限 px（可选，同上）
 *
 * 热键：按住 trigger 键时工作，松开停止。
 *   默认 VK_RBUTTON（鼠标右键，与游戏内开镜同一键）
 *   可用命令行第 3 个参数指定 VK 码（十进制），例如 0x05 表示鼠标侧键 1
 *
 * 编译：
 *   cl /nologo /O2 /W3 /utf-8 /Fe:bin\aim2.exe /Fo:obj\ test\aim2.c user32.lib winmm.lib
 */

#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

#define ANG_FILE    "C:\\ProgramData\\sc_ang.bin"
#define AIM_FILE    "C:\\ProgramData\\sc_aim.txt"
#define STATUS_FILE "C:\\ProgramData\\aim2_status.txt"
#define COUNT_FILE  "C:\\ProgramData\\aim2_count.txt"

typedef struct {
    unsigned int nonce;
    float pitch;
    float yaw;
    float cam[3];
    int   valid;
    int   lastDx;
    int   lastDy;
} ANG;

static double g_pxPerDeg  = 18.2;   /* 每度对应像素，会自标定 */
static double g_maxStepPx = 40.0;   /* 单次注入最大像素 */
static int    g_yawSign   = 1;
static unsigned long g_injectCount = 0;      /* yaw 注入方向，实测反向时设为 -1 */
static int    g_holdVk    = 0x02;   /* 默认 VK_RBUTTON（鼠标右键，与开镜同一键） */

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

static int ReadAim(double* pitch, double* yaw, double* pxPerDeg, double* maxStep)
{
    FILE* f;
    double a, b, c = -1, d = -1;

    f = fopen(AIM_FILE, "r");
    if (!f) return 0;
    if (fscanf(f, "%lf %lf", &a, &b) != 2) { fclose(f); return 0; }
    if (fscanf(f, "%lf", &c) != 1) c = -1;
    if (fscanf(f, "%lf", &d) != 1) d = -1;
    fclose(f);

    *pitch = a;
    *yaw = b;
    *pxPerDeg = c;
    *maxStep = d;
    return 1;
}

static void WriteStatus(const char* msg, double pitch, double yaw,
                        double tPitch, double tYaw)
{
    FILE* f = fopen(STATUS_FILE, "w");
    if (!f) return;
    fprintf(f, "%s pitch=%.2f yaw=%.2f tPitch=%.2f tYaw=%.2f ppd=%.1f\n",
            msg, pitch, yaw, tPitch, tYaw, g_pxPerDeg);
    fclose(f);
}

static void MoveMouse(int dx, int dy)
{
    INPUT in;
    ZeroMemory(&in, sizeof(in));
    in.type = INPUT_MOUSE;
    in.mi.dx = dx;
    in.mi.dy = dy;
    in.mi.dwFlags = MOUSEEVENTF_MOVE;
    SendInput(1, &in, sizeof(INPUT));
}

/* 把角度差归一化到 [-180, 180] */
static double NormYaw(double d)
{
    while (d >  180.0) d -= 360.0;
    while (d < -180.0) d += 360.0;
    return d;
}

int main(int argc, char** argv)
{
    ANG a;
    unsigned int lastNonce = 0;
    int active = 0;
    int iter = 0;
    double lastPitch = 0.0;
    int haveLast = 0;

    if (argc > 1) g_pxPerDeg  = atof(argv[1]);
    if (argc > 2) g_maxStepPx = atof(argv[2]);
    if (argc > 3) g_holdVk    = (int)strtol(argv[3], NULL, 0);
    if (argc > 4) g_yawSign   = (atoi(argv[4]) < 0) ? -1 : 1;

    timeBeginPeriod(1);

    printf("aim2: dual-axis aim agent\n");
    printf("  angle file : %s\n", ANG_FILE);
    printf("  aim file   : %s\n", AIM_FILE);
    printf("  px/deg %.1f   maxStep %.1f px   holdVk 0x%02X   yawSign %d\n",
           g_pxPerDeg, g_maxStepPx, g_holdVk, g_yawSign);
    printf("  hold the trigger key to aim, release to stop. Ctrl+C to quit.\n\n");
    fflush(stdout);

    while (1) {
        int held = (GetAsyncKeyState(g_holdVk) & 0x8000) != 0;

        if (!held) {
            if (active) {
                active = 0;
                WriteStatus("RELEASE", a.pitch, a.yaw, 0, 0);
                printf("  release\n");
                fflush(stdout);
            }
            haveLast = 0;
            Sleep(8);
            continue;
        }

        if (!ReadAng(&a)) { Sleep(2); continue; }

        /* 只在驱动推送更新时动作一次，避免用同一份旧数据重复注入导致过冲 */
        if (a.nonce == lastNonce) { Sleep(0); continue; }
        lastNonce = a.nonce;

        {
            double tPitch = 0.0, tYaw = 0.0, ppdOpt = -1.0, stepOpt = -1.0;
            double dPitch, dYaw, pxX, pxY;
            int dx, dy;

            if (!ReadAim(&tPitch, &tYaw, &ppdOpt, &stepOpt)) {
                if (active) { active = 0; WriteStatus("NO_TARGET", a.pitch, a.yaw, 0, 0); }
                Sleep(8);
                continue;
            }
            if (ppdOpt > 0.1 && ppdOpt < 500.0)  g_pxPerDeg  = ppdOpt;
            if (stepOpt > 0.5 && stepOpt < 300.0) g_maxStepPx = stepOpt;

            if (!active) {
                active = 1;
                iter = 0;
                WriteStatus("ACTIVE", a.pitch, a.yaw, tPitch, tYaw);
                printf("  engaged  target pitch=%.2f yaw=%.2f   current %.2f / %.2f\n",
                       tPitch, tYaw, a.pitch, a.yaw);
                fflush(stdout);
            }

            dPitch = tPitch - (double)a.pitch;
            dYaw   = NormYaw(tYaw - (double)a.yaw);

            /* 灵敏度自标定（仅用垂直轴，水平轴方向未定前不动它） */
            if (haveLast) {
                double dp = (double)a.pitch - lastPitch;
                if (fabs(dp) > 0.02 && fabs(dp) < 60.0) {
                    double est = fabs((double)a.lastDy) / fabs(dp);
                    if (est > 1.0 && est < 500.0) {
                        g_pxPerDeg = g_pxPerDeg * 0.9 + est * 0.1;
                    }
                }
            }

            if (fabs(dPitch) <= 0.12 && fabs(dYaw) <= 0.12) {
                lastPitch = a.pitch;
                haveLast = 1;
                a.lastDy = 0;
                if ((iter++ % 60) == 0) WriteStatus("ON_TARGET", a.pitch, a.yaw, tPitch, tYaw);
                Sleep(1);
                continue;
            }

            pxY = dPitch * g_pxPerDeg;
            pxX = dYaw * g_pxPerDeg * (double)g_yawSign;

            if (pxY >  g_maxStepPx) pxY =  g_maxStepPx;
            if (pxY < -g_maxStepPx) pxY = -g_maxStepPx;
            if (pxX >  g_maxStepPx) pxX =  g_maxStepPx;
            if (pxX < -g_maxStepPx) pxX = -g_maxStepPx;

            dy = (int)(pxY >= 0 ? (pxY + 0.5) : (pxY - 0.5));
            dx = (int)(pxX >= 0 ? (pxX + 0.5) : (pxX - 0.5));

            if (dx == 0 && dy == 0) {
                lastPitch = a.pitch;
                haveLast = 1;
                a.lastDy = 0;
                Sleep(1);
                continue;
            }

            MoveMouse(dx, dy);
            g_injectCount++;
            if ((g_injectCount % 20) == 0) {
                FILE* cf = fopen(COUNT_FILE, "w");
                if (cf) {
                    fprintf(cf, "inject=%lu curPitch=%.2f curYaw=%.2f tPitch=%.2f tYaw=%.2f dPitch=%.2f dYaw=%.2f dx=%d dy=%d ppd=%.1f\n",
                            g_injectCount, a.pitch, a.yaw, tPitch, tYaw, dPitch, dYaw, dx, dy, g_pxPerDeg);
                    fclose(cf);
                }
            }

            lastPitch = a.pitch;
            haveLast = 1;
            a.lastDy = dy;

            if ((iter++ % 40) == 0) {
                WriteStatus("MOVING", a.pitch, a.yaw, tPitch, tYaw);
                printf("  pitch=%.2f->%.2f (%.2f)  yaw=%.2f->%.2f (%.2f)  dx=%d dy=%d ppd=%.1f\n",
                       a.pitch, tPitch, dPitch, a.yaw, tYaw, dYaw, dx, dy, g_pxPerDeg);
                fflush(stdout);
            }
        }

        Sleep(0);
    }

    timeEndPeriod(1);
    return 0;
}
