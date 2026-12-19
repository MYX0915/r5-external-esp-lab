// ovl.cpp -- external ESP overlay
//   D3D11 分层窗口 + ImGui，数据来自驱动共享内存
//
// 性能设计（对应 UC 社区主流方案第 1/2/3 名）
//   ① 双线程分离
//        数据线程：读共享内存 -> W2S 投影 -> 写入 DrawCmd 列表，锁 60Hz
//        渲染线程：只按 DrawCmd 列表绘制 + Present，不做任何内存读取和矩阵运算
//   ② 渲染锁帧（默认 60），不再无限 while 全速跑
//   ③ SetWindowPos 只在游戏窗口位置/尺寸变化时调用
//        （每帧调用会强制 DWM 反复重整合屏，是隐形掉帧主因）
//   ④ 分层窗口属性只在初始化设置一次
//   ⑤ 调试文字默认关闭，F1 可开关
//
// 快捷键：INSERT 菜单   F1 调试信息   END 退出

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmsystem.h>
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
#pragma comment(lib, "dwmapi.lib")
#pragma comment(lib, "dxgi.lib")
#pragma comment(lib, "winmm.lib")

// ---------------- 共享内存布局（必须与 test/mdump.c 一致）----------------
#define SHM_MAGIC_ 0x4853444DUL
#define SHM_MAXENT  256
#define SHM_VERSION 3   /* 驱动当前导出 ver=3（+0x4050 recoil block）；结构前 64 字节不变 */
#define SKEL_NJ 15

#pragma pack(push, 8)
struct SHM_ENT {
    unsigned long long Inst;   // +0x00
    float X, Y, Z;             // +0x08
    int   Hp;                  // +0x14
    int   Team;                // +0x18
    unsigned long Kind;        // +0x1C 0=玩家 1=物资 2=交互 3=其它
    char  Name[24];            // +0x20
    unsigned long Shield;      // +0x38  m_shieldHealth   (gen>=36)
    unsigned long ShieldMax;   // +0x3C  m_shieldHealthMax
};
struct SHM_HDR {
    volatile LONG Seq;         // +0x00
    unsigned long Magic;       // +0x04
    unsigned long Version;     // +0x08
    unsigned long Count;       // +0x0C
    float Cam[3];              // +0x10
    float Ang[3];              // +0x1C
    float Pos[3];              // +0x28
    unsigned long Pad0;        // +0x34
    unsigned long long LocalInst; // +0x38
    unsigned long long Tick;      // +0x40
    unsigned long Ok;          // +0x48
    unsigned long Pad1;        // +0x4C
    SHM_ENT Ent[SHM_MAXENT];   // +0x50
};
#pragma pack(pop)

// ---------------- 骨骼喂入区（skel_feed.py 写，本进程读）----------------
// 为什么不让本进程自己去扫骨骼数组：本进程是外部进程，扫不了游戏堆。
// 只读驱动常驻在 Python 侧，由它定位每实体自己的动画缓冲，这里只负责画。
// 布局必须与 skel_feed.py 一致。
#pragma pack(push, 4)
struct SKEL_ENT {
    unsigned long long Inst;      // +0
    float P[SKEL_NJ * 3];         // +8   世界坐标关节
    float HeadR;                  // +188 头部圆圈半径（世界单位）
    int   Shield;                 // +192 当前护甲（entity+0x18C）
    int   ShieldMax;              // +196 护甲上限（entity+0x190）
    unsigned long Pad;            // +200
};
struct SKEL_HDR {
    volatile LONG  Seq;           // +0  奇数=写入中
    unsigned long  Magic;         // +4
    unsigned long  Version;       // +8
    unsigned long  Count;         // +12
    unsigned long  Tick;          // +16
    unsigned long  Rsv;           // +20
};
#pragma pack(pop)

#define SKEL_MAXENT 32

// ---------------- 视觉规范 ----------------
#define COL_ENEMY   IM_COL32(255, 59, 59, 255)
#define COL_TEAM    IM_COL32(74, 157, 255, 255)
#define COL_LOOT    IM_COL32(255, 209, 102, 255)
#define COL_SUPPLY  IM_COL32(63, 255, 181, 255)
#define COL_TRAP    IM_COL32(183, 148, 246, 255)
#define COL_TEXT    IM_COL32(255, 255, 255, 255)
#define COL_DEBUG   IM_COL32(0, 255, 180, 200)
#define COL_BONE    IM_COL32(0, 255, 90, 255)   // 真实骨骼
#define COL_BONE_DIM IM_COL32(0, 170, 70, 190)  // 比例骨架兜底（颜色更暗）

#define ENT_HEIGHT  72.0f          // Apex 站立高度（世界单位）

// ---------------- 线程间数据（数据线程写，渲染线程读）----------------
#define SKEL_MAGIC_ 0x4C454B53UL          // 'SKEL'

struct DrawCmd {
    float x0, y0, x1, y1;   // screen AABB rect (8-corner projection extents)
    float cx, cyHead;       // horizontal center / head point
    float feetX, feetY;     // projected origin (feet) - used by debug crosses
    float headX, headY;     // projected head point
    float distM;
    int   hp;
    int   team;
    unsigned long kind;
    bool  enemy;
    char  name[24];
    float wX, wY, wZ;      // world position (for calibration)
    bool  hasSkel;         // real joints projected below
    unsigned long long inst;   // entity instance, matches the feed entry
    int   shield;          // 当前护甲（喂入区提供）
    int   shieldMax;
    float skelX[SKEL_NJ];  // screen x of each real joint
    float skelY[SKEL_NJ];  // screen y of each real joint
    float headR;           // head circle radius in pixels
};

static DrawCmd      g_cmd[SHM_MAXENT];
static int          g_cmdCount = 0;
static SRWLOCK      g_cmdLock  = SRWLOCK_INIT;
static volatile LONG g_dataFrames = 0;
static float        g_lastCam[3] = { 0, 0, 0 };
static float        g_lastAng[3] = { 0, 0, 0 };
// ================= 内置喂骨器（移植 skel_feed.py，不再需要外部 Python）=================
// 走驱动 rdm：一次请求最多 128 段，可同时携带「扫描块 + 每实体 yaw/护甲 + 候选数组」，
// 因此每帧只有一次往返（驱动轮询 8ms，实测 45Hz 左右）。
#define BONE_STEPS     0x30
#define BONE_NB        46
#define BONE_JOINTS    15
#define BONE_CHUNK     0x40000
#define BONE_MAXARR    16
#define BONE_MAXPLAYER 16

static const unsigned long long kScanWin[2][2] = {
    { 0x28000000ULL, 0x2C000000ULL },
    { 0x46000000ULL, 0x4A000000ULL },
};
// 关节索引（相对矩阵段起点 + 对齐偏移）
static const int kJointIdx[BONE_JOINTS] = {
    12, 11, 4,          // 头 颈 髋
    14, 16, 18,         // 左肩 左肘 左腕
    21, 23, 25,         // 右肩 右肘 右腕
    27, 28, 29,         // 左大腿 左膝 左踝
    30, 31, 32          // 右大腿 右膝 右踝
};

struct BoneArrInfo { unsigned long long addr; float yaw; };
struct BoneOut {
    unsigned long long inst;
    bool  valid;
    float p[BONE_JOINTS][3];
    float radius;
    int   shield;
    int   shieldMax;
};

static BoneArrInfo g_boneArr[BONE_MAXARR];
static volatile LONG g_boneArrN = 0;
static unsigned long long g_scanAddr = kScanWin[0][0];
static int   g_scanWin = 0;
static BoneOut g_boneOut[BONE_MAXPLAYER];
static volatile LONG g_boneOutN = 0;
static SRWLOCK g_boneLock = SRWLOCK_INIT;
static volatile LONG g_boneFrames = 0;

static volatile LONG g_running = 1;

// ---------------- 全局 ----------------
static ID3D11Device*           g_dev = nullptr;
static ID3D11DeviceContext*    g_ctx = nullptr;
static IDXGISwapChain*         g_sc = nullptr;
static ID3D11RenderTargetView* g_rtv = nullptr;
static HWND                    g_win = nullptr;
static HWND                    g_game = nullptr;
static bool                    g_shmBad = false;
static unsigned long           g_shmGen = 0;

static HANDLE   g_map = nullptr;
static SHM_HDR* g_shm = nullptr;

// 骨骼喂入区
static HANDLE    g_feedMap = nullptr;
static SKEL_HDR* g_feed = nullptr;
static SKEL_ENT  g_feedSnap[SKEL_MAXENT];

static int g_w = 0, g_h = 0;

// 可调参数
// Measured from a full-resolution (1920x1080) screenshot by comparing the
// projected feet marker against the actual dummy feet:
//   left  dummy (17m): real x=517, projected x=568  -> ratio 1.130
//   right dummy (18m): real x=1258, projected x=1232 -> ratio 1.096
// fx_true / fx_current = 1.11  ->  fx_true = 600  ->  fovH = 114.5
// (The in-game slider value 90 does NOT equal the rendered horizontal FOV.)
static float g_fovH     = 106.1f;
/* 实时投影缩放：游戏在 *(base+0x5269E40)+0xD0 存 tan(FOV/2)，
 * 不开镜 1.3333 (=tan(106.3/2))，开镜按倍率压小（实测 0.9395）。
 * 用它做 W2S，开镜/变倍自动跟随，框不再相对缩小。 */
static volatile LONG g_tanHRaw = 0;   /* 浮点位模式，0 = 无效 */
static volatile LONG g_tanHTick = 0;  /* 写入时刻 */
static volatile float g_tanHEff = 0.0f;  /* 本轮实际用于投影的值 */   /* fitted from the camera matrix */
static float g_maxEnt   = 300.0f;
static float g_maxLoot  = 120.0f;
static float g_thick    = 1.5f;
static float g_entH     = 72.0f;   // 角色高度（世界单位）热键 Home/End
static float g_offX     = 0.0f;   /* no longer needed */    // 解算结果：FOV 修正后残余偏移为 0
static float g_halfW    = 16.0f;   // synthetic AABB half width (world units)
static float g_offY     = 0.0f;   /* no longer needed */    // 解算结果    // 屏幕纵向偏移像素 热键 PgUp/PgDn
static float g_boxWR    = 0.45f;   // 方框宽高比 热键 [ ]
static int   g_fpsCap   = 144;
/* 敌方边框/骨骼的提前量（秒）：补偿客户端插值造成的「慢半拍」 */
static float g_lead = 0.15f;   /* 手动提前量（关闭自适应时使用） */
static bool  g_leadAuto = true;  /* 自适应：按「距上次坐标更新的时间」外推 */
static bool  g_enemyBox = true;
static bool  g_teamBox  = true;
static bool  g_snap     = true;
static int   g_snapMax  = 3;
static bool  g_loot     = true;
static bool  g_headDot  = false;  // 红色头部圆圈：已有真实头骨圆圈，默认关闭
static bool  g_bones    = true;   // 真实骨骼（来自 skel_feed.py）
static bool  g_bonesFallback = false; // 不再兜底：没有真实骨骼就不画
static int   g_skeleton = 0;      // 比例骨架兜底 0=off 1=spine 2=+arms 3=+legs
static bool  g_showMenu = false;
static bool  g_debug    = false;

/* ---- 高抛雷预览（纯绘制，不产生任何输入）----
 * 物理参数沿用 nade-assist.ps1 的实测校准值。 */
static bool  g_nadePreview = true;
static const float NADE_V0    = 1330.0f;   /* 初速，单位/秒 */
static const float NADE_G     = 785.0f;    /* 重力 */
static const float NADE_FUSE  = 3.0f;      /* 引信时间 */
static const float NADE_OFF   = 40.0f;     /* 出手点相对相机前移 */

/* 闭环抬角（照搬 naim.c 的做法，但用 shm 推送的视角，不再需要 naim.exe）
 *   diff = 目标 pitch - 当前 pitch
 *   px   = diff * pxPerDeg，单次夹在 ±maxStep
 *   SendInput 注入一次位移；|diff| <= 0.15 停止
 *   pxPerDeg 用「上次注入量 / 实际变化」自校准（EMA 0.12） */
static bool  g_nadeAuto   = true;   /* 内置抬角：用 shm 实时实体坐标，默认开启 */
static bool  g_boneScan   = true;   /* 内置骨骼扫描开关 */
/* 可在 INSERT 菜单里实时标定的物理量。
 * 默认值取自 11-25 的 SkyNade 实测标定（提交 2933832 / 8307ebb）：
 *   引信 4.0s、重力≈734、命中初速≈1490（先设 1550 实测飞过头 4.2m 后修正）。
 * 旧版用的 1330/785/3.0 是另一套脚本的参数，套上来必然飞过头。 */
static float g_nadeV0        = 1330.0f;   /* 实际出手速度（命中所需 reqV 基准） */
static float g_nadeFuse      = 3.0f;      /* 引信秒数 */
static float g_nadeG         = 785.0f;    /* 重力 */
static float g_nadeOffset    = 40.0f;      /* 出手点前移 */
static float g_nadeRangeScale = 1.0f;     /* 射程系数 */
static float g_nadeHeadUp    = 0.0f;      /* 目标高度补偿 */
static float g_nadeAhead     = 0.8f;      /* 命中点前移（米）：落点偏近时加大 */
static volatile LONG g_nadeTargetValid = 0;
static volatile float g_nadeTargetPitch = 0.0f;
static float g_pxPerDeg   = 18.2f;
static float g_nadeMaxStep = 30.0f;
/* 目标锁定：按下 Shift+左键 的瞬间选中准星下的实体，之后即使视角抬起、
 * 方框离开准星也继续解算，直到松键。nade-agent 就是这个行为；
 * 之前每帧按准星重新选目标，视角一抬目标就丢，所以只能抬一小段。 */
static volatile LONG g_nadeLockValid = 0;
static unsigned long long g_nadeLockInst = 0;
static float g_nadeLockPitch = 0.0f;
static volatile LONG g_nadeLockReach = 0;
/* 全量实体位置表（不像绘制列表只含屏幕内的实体）：
 * 手雷锁定后视角抬高，目标会移出画面，若还从绘制列表里找就会「目标消失」
 * 导致抬角中断。这里由 DataThread 把所有敌方实体的世界坐标都记下来。 */
struct EntPos { unsigned long long inst; float x, y, z; };
static EntPos g_entPos[SHM_MAXENT];
static volatile LONG g_entPosN = 0;
static SRWLOCK g_entPosLock = SRWLOCK_INIT;

/* 权威坐标（KDU 项目实测的 arena 方案）：*(ent+0x170) 直接指向该实体在
 * 共享 Vector3 arena 里的槽，12 字节步长。与可见性无关，墙后也会更新。 */
struct ArenaPos {
    unsigned long long inst;
    float x, y, z;
    float vx, vy, vz;   /* 速度（单位/秒），用于两次采样之间外推 */
    DWORD tMs;
    int   valid;
};
static ArenaPos g_arenaPos[SHM_MAXENT];
static int      g_arenaNext = 0;
static volatile LONG g_arenaHits = 0;
static volatile LONG g_rmOk = 0;    /* 渲染矩阵成功发布次数 */
static volatile LONG g_rmMiss = 0;  /* 没有可用槽的次数 */
static volatile LONG g_rmReselect = 0;  /* 槽位重选次数 */
/* 物资物品 id：从实体 +0x15D4（m_customScriptInt）读到，按 Inst 键控。
 * 实测 prop_survival 上的值就是 SurvivalLootId（如 270），prop_script 恒为 0。 */
#define LOOT_MAX 96
/* 模型分类（cls）：0=未知 1=死亡箱(loot_bin) 2=制造台 3=其它 prop */
struct LootId {
    unsigned long long inst;
    int   id;
    int   cls;
    DWORD tMs;
    int   valid;
};
static LootId          g_lootId[LOOT_MAX];
static volatile LONG   g_lootN = 0;      /* 已发布的条数（调试用） */
static int             g_lootNext = 0;

/* 模型路径（*(ent+0x30)）-> 分类。路径字符串是共享常量，
 * 按指针缓存，每个新指针只同步读一次。
 * 实测：loot_bin = 死亡箱/武器箱（稳定存在于 cl_entitylist），
 *       crafting_replicator = 制造台，其余多为场景道具/生物。 */
#define MODEL_CACHE_MAX 128
struct ModelCls { unsigned long long ptr; int cls; };
static ModelCls g_modelCls[MODEL_CACHE_MAX];
static int      g_modelClsN = 0;
static volatile LONG g_lootCls1 = 0;  /* 上一轮分类为死亡箱的个数 */
static volatile LONG g_lootGathered = 0; /* 上一轮收集到的 prop 实体数 */

static int ClassifyModelPath(const char* p)
{
    if (!p || !p[0]) return 0;
    /* 死亡箱的模型名带 deathbox，先判断，避免被 loot_bin 规则吃掉 */
    if (strstr(p, "deathbox") || strstr(p, "death_box") ||
        strstr(p, "loot_bin_death")) return 5;
    if (strstr(p, "pilot_medium_empty")) return 5;   /* 玩家死亡箱 */
    if (strstr(p, "loot_bin"))           return 1;   /* 物资箱（SUPPLIES 箱） */
    if (strstr(p, "crafting_replicator")) return 2;  /* 制造台 */
    if (strstr(p, "prop_survival") ||
        strstr(p, "/loot_") || strstr(p, "survival/")) return 3;
    return 4;                                        /* 其它 */
}

static int ModelClassOf(unsigned long long modelPtr, int* needRead)
{
    *needRead = 0;
    for (int i = 0; i < g_modelClsN; i++)
        if (g_modelCls[i].ptr == modelPtr) return g_modelCls[i].cls;
    if (g_modelClsN < MODEL_CACHE_MAX) *needRead = 1;
    return 0;
}

static void ModelClassAdd(unsigned long long modelPtr, int cls)
{
    if (g_modelClsN >= MODEL_CACHE_MAX) return;
    g_modelCls[g_modelClsN].ptr = modelPtr;
    g_modelCls[g_modelClsN].cls = cls;
    g_modelClsN++;
}

/* 物品 id -> 显示名（外部表，方便随时补全，不用重新编译）
 * 文件：C:\ProgramData\loot_names.txt
 * 每行： id  名称  [颜色RRGGBB]
 * 启动时读一次，之后每 10 秒重读一次（改完立即生效）。
 */
#define LOOT_TABLE_MAX 512
struct LootNameRow { int id; char name[32]; unsigned long rgb; };
static LootNameRow g_lootTab[LOOT_TABLE_MAX];
static volatile LONG g_lootTabN = 0;

static void LootTableLoad()
{
    int n = 0;
    FILE* f = nullptr;
    if (fopen_s(&f, "C:\\ProgramData\\loot_names.txt", "r") == 0 && f) {
        char line[128];
        while (n < LOOT_TABLE_MAX && fgets(line, sizeof(line), f)) {
            if (line[0] == '#' || line[0] == '\n' || line[0] == '\r') continue;
            int id = 0;
            char nm[32] = { 0 };
            unsigned hex = 0;
            int got = sscanf_s(line, "%d %31s %x", &id, nm, (unsigned)sizeof(nm),
                               &hex);
            if (got < 1) continue;
            g_lootTab[n].id = id;
            strncpy_s(g_lootTab[n].name, sizeof(g_lootTab[n].name),
                      got >= 2 ? nm : "", _TRUNCATE);
            g_lootTab[n].rgb = (got >= 3) ? hex : 0;
            n++;
        }
        fclose(f);
    }
    g_lootTabN = n;
}

static const char* LootName(int id)
{
    LONG n = g_lootTabN;
    for (LONG i = 0; i < n; i++)
        if (g_lootTab[i].id == id) return g_lootTab[i].name;
    return nullptr;
}

static unsigned long LootColor(int id)
{
    LONG n = g_lootTabN;
    for (LONG i = 0; i < n; i++)
        if (g_lootTab[i].id == id) return g_lootTab[i].rgb;
    return 0;
}
static bool     g_arenaOn = true;    /* 渲染层实时坐标 *(ent+0xF88)+0xA0（实测 34Hz+） */
static SRWLOCK  g_arenaLock = SRWLOCK_INIT;

static void Log(const char* fmt, ...)
{
    FILE* f = nullptr;
    {
        char tp[512];
        DWORD tn = GetEnvironmentVariableA("TEMP", tp, (DWORD)sizeof(tp));
        if (tn == 0 || tn >= (DWORD)sizeof(tp))
            tn = GetEnvironmentVariableA("TMP", tp, (DWORD)sizeof(tp));
        if (tn > 0 && tn < (DWORD)sizeof(tp) - 16) {
            strcat_s(tp, sizeof(tp), "\\ovl_dbg.txt");
            fopen_s(&f, tp, "a");
        }
    }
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
    wchar_t name[64] = { 0 };
    HANDLE cur = nullptr;
    if (g_shm) return true;

    /* 调试/强制：OVL_SHM_GEN=47 直接绑定某个代号，绕开 current 被别的
     * 实例（如 mdump_hot gen=92）抢走导致的「拿到旧副本」问题。 */
    {
        char env[32] = { 0 };
        DWORD en = GetEnvironmentVariableA("OVL_SHM_GEN", env, sizeof(env));
        if (en > 0) {
            unsigned long gg = strtoul(env, nullptr, 10);
            if (gg > 0) {
                swprintf_s(name, L"Global\\mdump_shm_v%lu", gg);
                g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, name);
                if (g_map) {
                    g_shmGen = gg;
                    Log("shm: forced v%lu via OVL_SHM_GEN", gg);
                    goto map_view;
                }
                Log("shm: forced v%lu failed", gg);
            }
        }
    }

    cur = OpenFileMappingW(FILE_MAP_READ, FALSE, L"Global\\mdump_shm_current");
    if (!cur) cur = OpenFileMappingW(FILE_MAP_READ, FALSE, L"mdump_shm_current");
    if (cur) {
        unsigned long* cv = (unsigned long*)MapViewOfFile(cur, FILE_MAP_READ, 0, 0, 8);
        if (cv) {
            unsigned long magic = cv[0], gen = cv[1];
            if (magic == SHM_MAGIC_ && gen > 0 && gen < 100000) {
                swprintf_s(name, L"Global\\mdump_shm_v%lu", gen);
                g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, name);
                if (g_map) g_shmGen = gen;
            }
            UnmapViewOfFile(cv);
        }
        CloseHandle(cur);
    }
    /* current 可能被退出中的旧实例删掉（实测出现过 magic=0），
     * 所以再从高到低扫一遍 v30..v60，取「Magic 正确且 Seq 在动」的那一段。 */
    /* current 可能指向一个「代号高但不是 feed 中」的实例（实测：gen=92 的
     * mdump_hot 把 current 抢走了，而它的段我们无权打开）→ overlay 就拿着
     * 旧副本，框不动。所以真正的判据是「这个段的 Seq 还在涨」。
     * 遍历 v30..v120：打开 -> 看 Seq 在 30ms 内有没有变 -> 选在涨的那个。 */
    if (!g_map) {
        unsigned long bestGen = 0;
        unsigned long bestDelta = 0;
        HANDLE bestH = nullptr;
        for (unsigned long g = 120; g >= 30; g--) {
            wchar_t nm[64];
            swprintf_s(nm, L"Global\\mdump_shm_v%lu", g);
            HANDLE h = OpenFileMappingW(FILE_MAP_READ, FALSE, nm);
            if (!h) continue;
            unsigned long* cv2 = (unsigned long*)MapViewOfFile(h, FILE_MAP_READ,
                                                               0, 0, 0x1000);
            if (!cv2) { CloseHandle(h); continue; }
            unsigned long m0 = cv2[1];          /* header: Seq(0), Magic(4) */
            unsigned long s0 = cv2[0];
            bool good = (m0 == SHM_MAGIC_);
            if (good) {
                Sleep(30);
                unsigned long d = cv2[0] - s0;
                if (d > 0 && (d > bestDelta)) {
                    if (bestH) CloseHandle(bestH);
                    bestH = h;
                    bestGen = g;
                    bestDelta = d;
                } else {
                    UnmapViewOfFile(cv2);
                    CloseHandle(h);
                }
                continue;
            }
            UnmapViewOfFile(cv2);
            CloseHandle(h);
        }
        if (bestH) {
            g_map = bestH;
            g_shmGen = bestGen;
            Log("shm: live segment v%lu (seq+=%lu)", bestGen, bestDelta);
        }
    }

    if (!g_map) g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, L"Global\\mdump_shmV1");
    if (!g_map) g_map = OpenFileMappingW(FILE_MAP_READ, FALSE, L"mdump_shmV1");
    if (!g_map) return false;

map_view:
    g_shm = (SHM_HDR*)MapViewOfFile(g_map, FILE_MAP_READ, 0, 0, sizeof(SHM_HDR));
    if (!g_shm) { CloseHandle(g_map); g_map = nullptr; return false; }
    g_shmBad = (g_shm->Magic != SHM_MAGIC_ || g_shm->Version != SHM_VERSION);
    Log("shm ok magic=0x%X ver=%lu%s", g_shm->Magic, g_shm->Version, g_shmBad ? " MISMATCH" : "");
    return true;
}

static void ShmClose()
{
    if (g_shm) { UnmapViewOfFile(g_shm); g_shm = nullptr; }
    if (g_map) { CloseHandle(g_map); g_map = nullptr; }
    g_shmGen = 0;
}

// 驱动换了代号（重新映射）后，旧的段就没有写入者了。
// 这里定期检查 mdump_shm_current，发现代号变化就重新打开。
static void ShmRecheck()
{
    HANDLE cur = OpenFileMappingW(FILE_MAP_READ, FALSE, L"Global\\mdump_shm_current");
    if (!cur) cur = OpenFileMappingW(FILE_MAP_READ, FALSE, L"mdump_shm_current");
    if (!cur) return;
    unsigned long* cv = (unsigned long*)MapViewOfFile(cur, FILE_MAP_READ, 0, 0, 8);
    if (cv) {
        unsigned long magic = cv[0], gen = cv[1];
        UnmapViewOfFile(cv);
        if (magic == SHM_MAGIC_ && gen > 0 && gen != g_shmGen) {
            Log("driver gen %lu -> %lu, reopening shm", g_shmGen, gen);
            ShmClose();
            ShmOpen();
        }
    }
    CloseHandle(cur);
}

// ---------------- 骨骼喂入区 ----------------
// 命名段在跨进程时不可靠（本机实测 OpenFileMapping 拿不到），改用 %TEMP% 里
// 的文件做背衬映射，两侧都能稳定打开。
#define SKEL_FEED_FILE L"skel_feed.dat"

static bool SkelOpen()
{
    if (g_feed) return true;
    char dir[MAX_PATH] = { 0 };
    char path[MAX_PATH * 2] = { 0 };
    if (!GetTempPathA(MAX_PATH, dir)) return false;
    sprintf_s(path, "%s%s", dir, "skel_feed.dat");
    HANDLE hf = CreateFileA(path, GENERIC_READ,
                            FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr,
                            OPEN_EXISTING, 0, nullptr);
    if (hf == INVALID_HANDLE_VALUE) return false;
    g_feedMap = CreateFileMappingA(hf, nullptr, PAGE_READONLY, 0,
                                   (DWORD)(sizeof(SKEL_HDR) +
                                           sizeof(SKEL_ENT) * SKEL_MAXENT),
                                   nullptr);
    CloseHandle(hf);
    if (!g_feedMap) return false;
    g_feed = (SKEL_HDR*)MapViewOfFile(g_feedMap, FILE_MAP_READ, 0, 0,
                                      sizeof(SKEL_HDR) +
                                      sizeof(SKEL_ENT) * SKEL_MAXENT);
    if (!g_feed) { CloseHandle(g_feedMap); g_feedMap = nullptr; return false; }
    if (g_feed->Magic != SKEL_MAGIC_) {
        Log("skel feed magic mismatch 0x%lX", g_feed->Magic);
        UnmapViewOfFile(g_feed);
        g_feed = nullptr;
        CloseHandle(g_feedMap);
        g_feedMap = nullptr;
        return false;
    }
    Log("skel feed ok version=%lu", g_feed->Version);
    return true;
}

// 一致快照：Seq 为奇数时写入者正在改，重试即可
static unsigned SkelSnapshot()
{
    if (!g_feed && !SkelOpen()) return 0;
    const SKEL_ENT* ent = (const SKEL_ENT*)((const char*)g_feed +
                                            sizeof(SKEL_HDR));
    for (int t = 0; t < 4; t++) {
        LONG a = g_feed->Seq;
        if (a & 1) { YieldProcessor(); continue; }
        unsigned cnt = g_feed->Count;
        if (cnt > SKEL_MAXENT) cnt = SKEL_MAXENT;
        memcpy(g_feedSnap, ent, sizeof(SKEL_ENT) * cnt);
        if (g_feed->Seq == a) return cnt;
    }
    return 0;
}

// ---------------- 游戏窗口 ----------------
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

// ---------------- 投影 ----------------
struct Proj { float fx, fy; };

static bool W2S(const float cam[3], const float ang[3], float wx, float wy, float wz,
                const Proj& pr, int sw, int sh, float& ox, float& oy)
{
    /* Camera basis rebuilt from the view angles the driver already publishes.
     * Verified against the game's own camera-to-world matrix (module RVA
     * 0x6376390) to 0.01 degrees, so no matrix read is required here.
     *
     *   forward = ( cos p cos y,  cos p sin y, -sin p )
     *   right   = ( sin y,       -cos y,        0    )
     *   up      = ( cos y sin p,  sin y sin p,  cos p )
     *
     * The previous version used tan(dYaw)/tan(dPitch), which is only a
     * small-angle approximation and needed offX/offY to hide the error. */
    const float D2R = 3.14159265f / 180.0f;
    float p = ang[0] * D2R;
    float y = ang[1] * D2R;
    float cp = cosf(p), sp = sinf(p);
    float cy = cosf(y), sy = sinf(y);

    float fx = cp * cy, fy = cp * sy, fz = -sp;
    float rx = sy,      ry = -cy,     rz = 0.0f;
    float ux = cy * sp, uy = sy * sp, uz = cp;

    float dx = wx - cam[0], dy = wy - cam[1], dz = wz - cam[2];

    float vz = dx * fx + dy * fy + dz * fz;
    if (vz < 1.0f) return false;              /* behind the camera */

    float nx = (dx * rx + dy * ry + dz * rz) / vz;
    float ny = (dx * ux + dy * uy + dz * uz) / vz;

    ox = (sw / 2.0f) + nx * pr.fx;
    oy = (sh / 2.0f) - ny * pr.fx;            /* same scale on both axes */
    return true;
}

// ================= proportional skeleton =================
// Real animated bone matrices are unreachable here (see the project log,
// sections 222-223: the animation evaluator writes them into a short-lived
// buffer and anti-cheat blocks attaching a debugger). Apex also replaced the
// standard mstudiobone_t array with uint16 index tables, so the static bones
// are not a plain array either.
//
// So the skeleton is synthesised from the projected box: joints are placed at
// fixed fractions of the box, which keeps it correct for distance and for the
// crouch/prone cases (the box shortens, the skeleton follows).
static void DrawSkeleton(ImDrawList* dl, float x0, float y0, float x1, float y1,
                         ImU32 col, int stage)
{
    float w = x1 - x0, h = y1 - y0;
    if (w < 6.0f || h < 14.0f) return;

    struct J { float fx, fy; };
    const J head   = { 0.50f, 0.04f };
    const J neck   = { 0.50f, 0.12f };
    const J chest  = { 0.50f, 0.28f };
    const J pelvis = { 0.50f, 0.52f };
    const J lsho   = { 0.32f, 0.24f }, rsho = { 0.68f, 0.24f };
    const J lelb   = { 0.26f, 0.38f }, relb = { 0.74f, 0.38f };
    const J lhand  = { 0.24f, 0.50f }, rhand = { 0.76f, 0.50f };
    const J lhip   = { 0.38f, 0.54f }, rhip = { 0.62f, 0.54f };
    const J lknee  = { 0.37f, 0.76f }, rknee = { 0.63f, 0.76f };
    const J lfoot  = { 0.36f, 0.98f }, rfoot = { 0.64f, 0.98f };

    auto P = [&](const J& j) {
        return ImVec2(x0 + j.fx * w, y0 + j.fy * h);
    };
    const float TH = 1.4f;

    /* stage 1: spine */
    dl->AddLine(P(head), P(neck), col, TH);
    dl->AddLine(P(neck), P(chest), col, TH);
    dl->AddLine(P(chest), P(pelvis), col, TH);
    dl->AddCircleFilled(P(head), 2.5f, col);

    if (stage >= 2) {
        dl->AddLine(P(neck), P(lsho), col, TH);
        dl->AddLine(P(lsho), P(lelb), col, TH);
        dl->AddLine(P(lelb), P(lhand), col, TH);
        dl->AddLine(P(neck), P(rsho), col, TH);
        dl->AddLine(P(rsho), P(relb), col, TH);
        dl->AddLine(P(relb), P(rhand), col, TH);
    }
    if (stage >= 3) {
        dl->AddLine(P(pelvis), P(lhip), col, TH);
        dl->AddLine(P(lhip), P(lknee), col, TH);
        dl->AddLine(P(lknee), P(lfoot), col, TH);
        dl->AddLine(P(pelvis), P(rhip), col, TH);
        dl->AddLine(P(rhip), P(rknee), col, TH);
        dl->AddLine(P(rknee), P(rfoot), col, TH);
    }
}

// ================= 真实骨骼绘制 =================
// 用户指定画法：9 条线 + 1 个头部圆圈，关节来自真实骨骼矩阵。
// 关节顺序与 skel_feed.py 一致：
//   0 头  1 颈  2 骨盆
//   3/4/5   左肩 左肘 左腕      6/7/8   右肩 右肘 右腕
//   9/10/11 左髋 左膝 左踝     12/13/14 右髋 右膝 右踝
static const int SKEL_LINES[9][2] = {
    { 1,  2},                  // 颈 -> 骨盆（躯干）
    { 3,  4}, { 4,  5},        // 左大臂 / 左小臂
    { 6,  7}, { 7,  8},        // 右大臂 / 右小臂
    { 9, 10}, {10, 11},        // 左大腿 / 左小腿
    {12, 13}, {13, 14},        // 右大腿 / 右小腿
};

static void DrawRealSkeleton(ImDrawList* dl, const DrawCmd& d, ImU32 col,
                             float th)
{
    const float w = (float)g_w, h = (float)g_h;
    const float bh = d.y1 - d.y0;
    if (bh < 4.0f) return;

    /* 一致性校验：正确的数组来自这具身体自己，投影后头应贴在框顶、
     * 脚应贴在框底。错配的数组（道具、别的模型、旧缓冲）在这里被挡下，
     * 否则会画出斜穿屏幕的乱线。 */
    if (d.skelX[0] < -1e8f) return;
    if (d.skelY[0] < d.y0 - 0.25f * bh || d.skelY[0] > d.y0 + 0.45f * bh)
        return;
    float feet = (d.skelY[11] > d.skelY[14]) ? d.skelY[11] : d.skelY[14];
    if (feet < d.y1 - 0.45f * bh || feet > d.y1 + 0.25f * bh) return;

    for (int i = 0; i < 9; i++) {
        int a = SKEL_LINES[i][0], b = SKEL_LINES[i][1];
        if (d.skelX[a] < -1e8f || d.skelX[b] < -1e8f) continue;
        if (d.skelX[a] < -100.0f || d.skelX[a] > w + 100.0f) continue;
        if (d.skelX[b] < -100.0f || d.skelX[b] > w + 100.0f) continue;
        if (d.skelY[a] < -100.0f || d.skelY[a] > h + 100.0f) continue;
        if (d.skelY[b] < -100.0f || d.skelY[b] > h + 100.0f) continue;
        dl->AddLine(ImVec2(d.skelX[a], d.skelY[a]),
                    ImVec2(d.skelX[b], d.skelY[b]), col, th);
    }
    dl->AddCircle(ImVec2(d.skelX[0], d.skelY[0]), d.headR, col, 16, th);
}

/* ---- 高抛雷参数（与 nade-agent.ps1 / naim.c 完全一致）----
 * 仰角解算与闭环抬角都已并入本进程，不再需要 naim.exe 与 sc_target.txt。
 * 启动时顺手删掉遗留的目标文件，避免旧版 naim.exe 还在按老目标抬角。 */
static const char* NADE_TARGET_FILE = "C:\\ProgramData\\sc_target.txt";

static ImU32 HpColor(float frac)
{
    if (frac < 0.0f) frac = 0.0f;
    if (frac > 1.0f) frac = 1.0f;
    int r, g;
    if (frac < 0.5f) { r = 255; g = (int)(frac * 2.0f * 214.0f); }
    else { r = (int)(255.0f - (frac - 0.5f) * 2.0f * 196.0f); g = 255; }
    return IM_COL32(r, g, 59, 255);
}

// ================= 数据线程：读共享内存 + 投影 =================
static DWORD WINAPI DataThread(LPVOID)
{
    Log("data thread start");
    while (g_running) {
        DWORD t0 = GetTickCount();
        static DWORD lastRecheck = 0;
        static DWORD lastLog = 0;

        if (t0 - lastRecheck > 2000) { lastRecheck = t0; ShmRecheck(); }
        if (!g_shm && !ShmOpen()) { Sleep(200); continue; }

        int sw = g_w, sh = g_h;
        if (sw <= 0 || sh <= 0) { Sleep(50); continue; }

        static SHM_HDR snap;
        bool got = false;
        for (int t = 0; t < 3; t++) {
            LONG a = g_shm->Seq;
            if (a & 1) { YieldProcessor(); continue; }
            memcpy(&snap, (const void*)g_shm, sizeof(SHM_HDR));
            if (g_shm->Seq == a) { got = true; break; }
        }
        if (!got) { Sleep(1); continue; }

        int n = 0;
        if (snap.Ok && snap.Count) {
            float tanH = 0.0f;
        {
            LONG bits = g_tanHRaw;
            LONG when = g_tanHTick;
            if (bits && when && (LONG)(GetTickCount() - when) < 3000) {
                float v;
                memcpy(&v, &bits, 4);
                if (v > 0.05f && v < 8.0f) tanH = v;
            }
        }
        g_tanHEff = tanH;   /* 0 表示正在用固定 FOV */
        const float fovRad = (tanH > 0.0f)
                                 ? (2.0f * atanf(tanH))
                                 : (g_fovH * 3.14159265f / 180.0f);
            Proj pr;
            pr.fx = (sw / 2.0f) / tanf(fovRad / 2.0f);
            float fovV = 2.0f * atanf(tanf(fovRad / 2.0f) * ((float)sh / (float)sw));
            pr.fy = (sh / 2.0f) / tanf(fovV / 2.0f);

            unsigned cnt = snap.Count;
            if (cnt > SHM_MAXENT) cnt = SHM_MAXENT;

            /* 每 5 秒把 shm 里的实体原样打一遍（名字/kind/hp/距离），
             * 用来确认「侧边假人」到底有没有被驱动发布、被分类成什么。 */
            {
                static DWORD lastDump = 0;
                DWORD dn = GetTickCount();
                if (dn - lastDump > 5000) {
                    lastDump = dn;
                    Log("shm dump cnt=%u", cnt);
                    for (unsigned i = 0; i < cnt && i < 12; i++) {
                        const SHM_ENT& e = snap.Ent[i];
                        Log("  [%u] kind=%lu hp=%ld team=%ld inst=0x%llX "
                            "pos=(%.0f,%.0f,%.0f) name=%s", i, e.Kind, e.Hp,
                            e.Team, e.Inst, e.X, e.Y, e.Z, e.Name);
                    }
                }
            }

            /* 先把所有敌方实体的世界坐标记进全量表（含屏幕外的），
             * 供手雷锁定使用；绘制列表只含屏幕内的实体，不能用。 */
            {
                int pn = 0;
                for (unsigned i = 0; i < cnt && pn < SHM_MAXENT; i++) {
                    const SHM_ENT& e = snap.Ent[i];
                    if (e.Kind != 0 || e.Hp <= 0) continue;
                    g_entPos[pn].inst = e.Inst;
                    g_entPos[pn].x = e.X;
                    g_entPos[pn].y = e.Y;
                    g_entPos[pn].z = e.Z;
                    pn++;
                }
                AcquireSRWLockExclusive(&g_entPosLock);
                InterlockedExchange(&g_entPosN, pn);
                ReleaseSRWLockExclusive(&g_entPosLock);
            }

                /* 位置更新率统计：必须按 Inst 比对，不能按下标。
                 * 驱动每轮重新枚举实体，snap.Ent[i] 的 i 可能指向不同实体，
                 * 按下标比会得到「11554 u/s」这种不可能的位移。 */
                {
                    struct StatEnt {
                        unsigned long long inst;
                        float px, py, pz;
                        int   changes;
                        float travel;
                    };
                    static StatEnt st[SHM_MAXENT];
                    static int stN = 0;
                    static DWORD statMs3 = 0;
                    float totalHz = 0.0f;
                    int totalChanges = 0;

                    DWORD nowMs = GetTickCount();
                    if (statMs3 == 0) statMs3 = nowMs;

                    int n2 = (int)cnt;
                    for (int i = 0; i < n2 && i < SHM_MAXENT; i++) {
                        const SHM_ENT& e = snap.Ent[i];
                        if (e.Kind != 0 || e.Hp <= 0) continue;

                        int slot = -1;
                        for (int k = 0; k < stN; k++) {
                            if (st[k].inst == e.Inst) { slot = k; break; }
                        }
                        if (slot < 0) {
                            if (stN >= SHM_MAXENT) continue;
                            slot = stN++;
                            st[slot].inst = e.Inst;
                            st[slot].px = e.X;
                            st[slot].py = e.Y;
                            st[slot].pz = e.Z;
                            st[slot].changes = 0;
                            st[slot].travel = 0.0f;
                            continue;
                        }
                        float dx3 = e.X - st[slot].px;
                        float dy3 = e.Y - st[slot].py;
                        float dz3 = e.Z - st[slot].pz;
                        if (dx3 * dx3 + dy3 * dy3 + dz3 * dz3 > 0.01f) {
                            st[slot].changes++;
                            st[slot].travel += sqrtf(dx3 * dx3 + dy3 * dy3 +
                                                     dz3 * dz3);
                            st[slot].px = e.X;
                            st[slot].py = e.Y;
                            st[slot].pz = e.Z;
                        }
                    }

                    if (nowMs - statMs3 >= 2000) {
                        double secs = (nowMs - statMs3) / 1000.0;
                        /* 先按变化次数排序，输出前 3 */
                        for (int rank = 0; rank < 3; rank++) {
                            int bi = -1, bv = 0;
                            for (int k = 0; k < stN; k++) {
                                if (st[k].changes > bv) { bv = st[k].changes; bi = k; }
                            }
                            if (bi < 0) break;
                            if (rank == 0)
                                Log("pos update | top3 (by Inst):");
                            Log("   inst=0x%llX  %.1f Hz  avg_speed=%.0f u/s",
                                st[bi].inst, bv / secs,
                                st[bi].travel / (float)secs);
                            st[bi].changes = 0;
                            st[bi].travel = 0.0f;
                        }
                        for (int k = 0; k < stN; k++) {
                            totalChanges += st[k].changes;
                            st[k].changes = 0;
                            st[k].travel = 0.0f;
                        }
                        totalHz = (float)(totalChanges / secs);
                        Log("   (total %.1f Hz, tracked %d players)", totalHz, stN);
                        statMs3 = nowMs;
                    }
                }

            /* 本地玩家队伍：真人的名字都叫 "player"，只能靠 team 区分敌我 */
            LONG localTeam = -1;
            for (unsigned i = 0; i < cnt; i++) {
                if (snap.Ent[i].Inst == snap.LocalInst &&
                    snap.Ent[i].Kind == 0 && snap.Ent[i].Hp > 0) {
                    localTeam = snap.Ent[i].Team;
                    break;
                }
            }

            for (unsigned i = 0; i < cnt; i++) {
                const SHM_ENT& e = snap.Ent[i];

                /* 提前量补偿：Apex 客户端渲染的位置比实体 m_vecOrigin 超前约
                 * 100ms（插值），直接画 origin 会「慢半拍」。这里用相邻两帧的
                 * 位移算出速度，再把绘制点前推 lead 秒，正好追上画面。 */
                float ex = e.X, ey = e.Y, ez = e.Z;
                {
                    static struct { unsigned long long inst; float x, y, z;
                                    float vx, vy, vz; DWORD t; bool init; }
                        vel[SHM_MAXENT] = {};
                    static int velNext = 0;
                    DWORD nowMs = GetTickCount();
                    int slot = -1;
                    for (int k = 0; k < SHM_MAXENT; k++) {
                        if (vel[k].init && vel[k].inst == e.Inst) {
                            slot = k;
                            break;
                        }
                    }
                    if (slot < 0) {
                        slot = velNext;
                        velNext = (velNext + 1) % SHM_MAXENT;
                        vel[slot].inst = e.Inst;
                        vel[slot].x = e.X;
                        vel[slot].y = e.Y;
                        vel[slot].z = e.Z;
                        vel[slot].vx = vel[slot].vy = vel[slot].vz = 0.0f;
                        vel[slot].t = nowMs;
                        vel[slot].init = true;
                    } else {
                        float dts = (nowMs - vel[slot].t) / 1000.0f;
                        float ddx = e.X - vel[slot].x;
                        float ddy = e.Y - vel[slot].y;
                        float ddz = e.Z - vel[slot].z;
                        if (dts > 0.004f &&
                            (ddx * ddx + ddy * ddy + ddz * ddz) > 0.0004f) {
                            /* 只在新位置出现时更新速度（坐标本身更新较慢），
                             * 用 EMA 平滑，避免抖动 */
                            float nvx = ddx / dts, nvy = ddy / dts,
                                  nvz = ddz / dts;
                            vel[slot].vx = vel[slot].vx * 0.4f + nvx * 0.6f;
                            vel[slot].vy = vel[slot].vy * 0.4f + nvy * 0.6f;
                            vel[slot].vz = vel[slot].vz * 0.4f + nvz * 0.6f;
                            vel[slot].x = e.X;
                            vel[slot].y = e.Y;
                            vel[slot].z = e.Z;
                            vel[slot].t = nowMs;
                        }
                    }
                    float lead = g_lead;
                    if (g_leadAuto) {
                        /* 坐标是「隔一段时间才写一次」，外推量取「距上次写入的时间」，
                         * 靶场 NPC(~1Hz) 自动 0.4s，真实玩家(~20Hz) 自动 0.05s */
                        lead = (nowMs - vel[slot].t) / 1000.0f;
                        if (lead < 0.03f) lead = 0.03f;
                        if (lead > 0.45f) lead = 0.45f;
                    }
                    if (e.Kind == 0 && lead > 0.0f) {
                        ex += vel[slot].vx * lead;
                        ey += vel[slot].vy * lead;
                        ez += vel[slot].vz * lead;
                    }
                }

                /* 权威坐标优先：arena 槽（与可见性无关） */
                if (g_arenaOn) {
                    DWORD nowA = GetTickCount();
                    AcquireSRWLockShared(&g_arenaLock);
                    for (int s = 0; s < SHM_MAXENT; s++) {
                        if (g_arenaPos[s].valid &&
                            g_arenaPos[s].inst == e.Inst &&
                            nowA - g_arenaPos[s].tMs < 300) {
                            /* 外推：采样是 ~62Hz，绘制是 ~123fps，
                             * 不外推的话同一坐标会被画两帧再跳一下（看起来掉帧）。
                             * 外推量限制在 80ms 内，避免长间隔时冲过头。 */
                            float age = (float)(nowA - g_arenaPos[s].tMs) / 1000.0f;
                            if (age > 0.080f) age = 0.080f;
                            ex = g_arenaPos[s].x + g_arenaPos[s].vx * age;
                            ey = g_arenaPos[s].y + g_arenaPos[s].vy * age;
                            ez = g_arenaPos[s].z + g_arenaPos[s].vz * age;
                            break;
                        }
                    }
                    ReleaseSRWLockShared(&g_arenaLock);
                }

                float dx = ex - snap.Cam[0], dy = ey - snap.Cam[1],
                      dz = ez - snap.Cam[2];

                float dist = sqrtf(dx * dx + dy * dy + dz * dz);
                float distM = dist / 39.37f;

                bool player = (e.Kind == 0);
                /* kind 2/3 是驱动没能分类的条目（对局里会混进大量这类垃圾，
                 * 名字读到空、坐标重复），直接丢掉，避免画出一堆乱框 */
                if (e.Kind == 2 || e.Kind == 3) continue;
                int  cls2 = 0;
                bool deathbox = false;
                if (player) {
                    if (e.Hp <= 0) {
                        /* hp<=0 的 player 类：只有模型是死亡箱才画 */
                        DWORD nowD = GetTickCount();
                        for (int q = 0; q < LOOT_MAX; q++) {
                            if (g_lootId[q].valid &&
                                g_lootId[q].inst == e.Inst &&
                                nowD - g_lootId[q].tMs < 2000) {
                                cls2 = g_lootId[q].cls;
                                break;
                            }
                        }
                        if (cls2 != 5) continue;
                        if (distM > g_maxLoot) continue;
                        deathbox = true;
                    } else {
                        if (distM > g_maxEnt) continue;
                        /* 同队不画（本地队伍未知时先全当敌人） */
                        if (localTeam >= 0 && e.Team == localTeam) continue;
                    }
                } else {
                    if (distM > g_maxLoot) continue;
                    /* 按模型路径分类，只画死亡箱（cls==1）。
                     * 跳板/滑索/制造台/生物/场景道具全部过滤，
                     * 否则画面全是乱框（实测之前全标在跳板上）。 */
                    DWORD nowL3 = GetTickCount();
                    for (int q = 0; q < LOOT_MAX; q++) {
                        if (g_lootId[q].valid &&
                            g_lootId[q].inst == e.Inst &&
                            nowL3 - g_lootId[q].tMs < 2000) {
                            cls2 = g_lootId[q].cls;
                            break;
                        }
                    }
                    if (cls2 != 1 && cls2 != 5) continue;
                }

                // Synthetic AABB: project 8 world corners, take screen extents.
                // Real m_vecMins/m_vecMaxs are unavailable (offsets stale in this
                // build), so the box is built from origin plus a tunable half width.
                // Projecting the real world width makes the box adapt to perspective
                // instead of using a fixed height/width ratio.
                float hw = g_halfW;
                float px[8], py[8];
                int g2 = 0;
                for (int ci = 0; ci < 8; ci++) {
                    float wx = ex + ((ci & 1) ? hw : -hw);
                    float wy = ey + ((ci & 2) ? hw : -hw);
                    float wz = ez + ((ci & 4) ? g_entH : 0.0f);
                    if (W2S(snap.Cam, snap.Ang, wx, wy, wz, pr, sw, sh, px[g2], py[g2])) {
                        px[g2] += g_offX; py[g2] += g_offY;
                        g2++;
                    }
                }
                if (g2 < 2) continue;

                float mnx = px[0], mxx = px[0], mny = py[0], mxy = py[0];
                for (int ci = 1; ci < g2; ci++) {
                    if (px[ci] < mnx) mnx = px[ci];
                    if (px[ci] > mxx) mxx = px[ci];
                    if (py[ci] < mny) mny = py[ci];
                    if (py[ci] > mxy) mxy = py[ci];
                }
                float bh = mxy - mny;
                if (bh < 3.0f || bh > sh * 2.5f) continue;
                if (mxx < 0 || mnx > sw) continue;
                if (mxy < 0 || mny > sh) continue;

                DrawCmd& c = g_cmd[n];
                c.x0 = mnx; c.y0 = mny; c.x1 = mxx; c.y1 = mxy;
                {
                    float fx2, fy2, hx2, hy2;
                    if (W2S(snap.Cam, snap.Ang, e.X, e.Y, e.Z, pr, sw, sh, fx2, fy2)) {
                        c.feetX = fx2 + g_offX; c.feetY = fy2 + g_offY;
                    } else { c.feetX = -1; c.feetY = -1; }
                    if (W2S(snap.Cam, snap.Ang, ex, ey, ez + g_entH, pr, sw, sh, hx2, hy2)) {
                        c.headX = hx2 + g_offX; c.headY = hy2 + g_offY;
                    } else { c.headX = -1; c.headY = -1; }
                }
                c.cx = (mnx + mxx) * 0.5f;
                c.cyHead = mny + bh * 0.10f;
                c.distM = distM;
                c.hp = e.Hp; c.team = e.Team; c.kind = e.Kind;
                c.enemy = player && !deathbox;
                c.wX = ex; c.wY = ey; c.wZ = ez;
                memcpy(c.name, e.Name, 24);
                c.name[23] = 0;
                /* 物资：把 id 查出来换成可读名字（id 从实体 +0x15D4 读） */
                if (!player || deathbox) {
                    if (cls2 == 5) memcpy(c.name, "\xE6\xAD\xBB\xE4\xBA\xA1\xE7\xAE\xB1", 10);
                    else            memcpy(c.name, "\xE7\x89\xA9\xE8\xB5\x84\xE7\xAE\xB1", 10);
                    c.name[23] = 0;
                    DWORD nowL2 = GetTickCount();
                    for (int q = 0; q < LOOT_MAX; q++) {
                        if (g_lootId[q].valid && g_lootId[q].inst == e.Inst &&
                            nowL2 - g_lootId[q].tMs < 2000) {
                            int lid = g_lootId[q].id;
                            c.hp = lid;
                            const char* nm2 = LootName(lid);
                            if (nm2) {
                                strncpy_s(c.name, 24, nm2, _TRUNCATE);
                            } else if (lid > 0) {
                                sprintf_s(c.name, 24, "物资#%d", lid);
                            }
                            break;
                        }
                    }
                }

                /* 真实骨骼：喂入区里按实例地址取这具身体自己的关节 */
                c.inst = (unsigned long long)e.Inst;
                c.hasSkel = false;
                c.headR = 8.0f;
                /* 护甲直接取自驱动共享内存（与血量同一条 100Hz 推送），
                 * 喂入区只在老驱动（gen<36，ShieldMax 恒为 0）时兜底 */
                c.shield = (int)e.Shield;
                c.shieldMax = (int)e.ShieldMax;

                /* 内置喂骨器：按实例地址取这具身体的关节（世界坐标），
                 * 再投影并按「头贴框顶、脚贴框底」校验，误差过大就不画。 */
                {
                    BoneOut bo;
                    bool have = false, found = false;
                    AcquireSRWLockShared(&g_boneLock);
                    int bn = g_boneOutN;
                    for (int s = 0; s < bn; s++) {
                        if (g_boneOut[s].inst != (unsigned long long)e.Inst)
                            continue;
                        bo = g_boneOut[s];
                        found = true;
                        have = bo.valid;
                        break;
                    }
                    ReleaseSRWLockShared(&g_boneLock);
                    /* 老驱动（gen<36）shm 里没有护甲，用内置读到的值兜底 */
                    if (found && c.shieldMax <= 0 && bo.shieldMax > 0) {
                        c.shield = bo.shield;
                        c.shieldMax = bo.shieldMax;
                    }

                    if (have) {
                        float sx[SKEL_NJ], sy[SKEL_NJ];
                        bool any = false;
                        for (int j = 0; j < SKEL_NJ; j++) {
                            float pj, qj;
                            if (W2S(snap.Cam, snap.Ang, bo.p[j][0], bo.p[j][1],
                                    bo.p[j][2], pr, sw, sh, pj, qj)) {
                                sx[j] = pj; sy[j] = qj; any = true;
                            } else {
                                sx[j] = -1e9f; sy[j] = -1e9f;
                            }
                        }
                        float feet = (sy[11] > sy[14]) ? sy[11] : sy[14];
                        float err = fabsf(sy[0] - mny) + fabsf(feet - mxy);
                        if (sx[0] < -1e8f) err += 1e6f;
                        if (any && err <= 0.55f * bh) {
                            for (int j = 0; j < SKEL_NJ; j++) {
                                c.skelX[j] = sx[j]; c.skelY[j] = sy[j];
                            }
                            c.headR = 8.0f;
                            float hx, hy, hx2, hy2;
                            if (W2S(snap.Cam, snap.Ang, bo.p[0][0], bo.p[0][1],
                                    bo.p[0][2], pr, sw, sh, hx, hy) &&
                                W2S(snap.Cam, snap.Ang, bo.p[0][0], bo.p[0][1],
                                    bo.p[0][2] + bo.radius, pr, sw, sh, hx2, hy2)) {
                                float rr = sqrtf((hx2 - hx) * (hx2 - hx) +
                                                 (hy2 - hy) * (hy2 - hy));
                                if (rr > 1.5f && rr < 60.0f) c.headR = rr;
                            }
                            c.hasSkel = true;
                        }
                    }
                }
                n++;
                if (n >= SHM_MAXENT) break;
            }
        }

        g_lastCam[0] = snap.Cam[0]; g_lastCam[1] = snap.Cam[1]; g_lastCam[2] = snap.Cam[2];
        g_lastAng[0] = snap.Ang[0]; g_lastAng[1] = snap.Ang[1];

        AcquireSRWLockExclusive(&g_cmdLock);
        g_cmdCount = n;
        ReleaseSRWLockExclusive(&g_cmdLock);
        InterlockedIncrement(&g_dataFrames);

        if (t0 - lastLog > 1000) {
            lastLog = t0;
            {
                static DWORD lastTab = 0;
                DWORD nowT = GetTickCount();
                if (nowT - lastTab > 10000) { lastTab = nowT; LootTableLoad(); }
            }
            Log("diag ok=%lu cnt=%lu n=%d cam=(%.0f,%.0f,%.0f) ang=(%.1f,%.1f) sw=%d sh=%d tanH=%.4f loot=%ld/%ld rm=%ld miss=%ld reselect=%ld",
                snap.Ok, snap.Count, n, snap.Cam[0], snap.Cam[1], snap.Cam[2],
                snap.Ang[0], snap.Ang[1], sw, sh, (float)g_tanHEff,
                (long)g_lootCls1, (long)g_lootGathered,
                (long)InterlockedExchange(&g_rmOk, 0),
                (long)InterlockedExchange(&g_rmMiss, 0),
                (long)InterlockedExchange(&g_rmReselect, 0));
            for (int q = 0; q < n && q < 3; q++) {
                Log("  cmd[%d] box=(%.0f,%.0f)-(%.0f,%.0f) d=%.1f kind=%lu "
                    "skel=%d shield=%d/%d",
                    q, g_cmd[q].x0, g_cmd[q].y0, g_cmd[q].x1, g_cmd[q].y1,
                    g_cmd[q].distM, g_cmd[q].kind, (int)g_cmd[q].hasSkel,
                    g_cmd[q].shield, g_cmd[q].shieldMax);
            }
        }

        DWORD el = GetTickCount() - t0;
        /* 数据线程独立于渲染上限：至少 200Hz 取数，边框才跟得上移动目标 */
            DWORD period = (g_fpsCap >= 120) ? 4 : ((g_fpsCap > 0) ? (1000 / g_fpsCap) : 16);
        if (el < period) Sleep(period - el); else Sleep(1);
    }
    Log("data thread exit");
    return 0;
}

static bool MatOK(const float* f)
{
    for (int r = 0; r < 3; r++) {
        const float* v = f + r * 4;
        float n = sqrtf(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
        if (n < 0.85f || n > 1.15f) return false;
    }
    const float* r0 = f + 0;
    const float* r1 = f + 4;
    const float* r2 = f + 8;
    float d01 = r0[0] * r1[0] + r0[1] * r1[1] + r0[2] * r1[2];
    float d02 = r0[0] * r2[0] + r0[1] * r2[1] + r0[2] * r2[2];
    float d12 = r1[0] * r2[0] + r1[1] * r2[1] + r1[2] * r2[2];
    return fabsf(d01) < 0.2f && fabsf(d02) < 0.2f && fabsf(d12) < 0.2f;
}

static int FitShift(const float m[BONE_NB][12])
{
    int spread = 0;
    for (int i = 0; i < BONE_NB; i++) {
        float x = m[i][3], y = m[i][7], z = m[i][11];
        if (x * x + y * y + z * z > 9.0f) spread++;
    }
    if (spread < 25) return -99;      /* 零填充块只有 0~4 根 */
    int best = -1, bestS = -99;
    for (int s = -4; s <= 4; s++) {
        if (s + 32 >= BONE_NB) continue;
        int score = 0;
        if (fabsf(m[s][11]) <= 3.0f) score++;
        if (m[s + 12][11] > m[s + 11][11] && m[s + 11][11] > m[s + 4][11])
            score += 2;
        if (m[s + 27][11] > m[s + 28][11] && m[s + 28][11] > m[s + 29][11])
            score += 2;
        if (m[s + 30][11] > m[s + 31][11] && m[s + 31][11] > m[s + 32][11])
            score += 2;
        float span = m[s + 12][11] - m[s + 29][11];
        if (span >= 30.0f && span <= 80.0f) score++;
        if (score > best) { best = score; bestS = s; }
    }
    return (best >= 6) ? bestS : -99;
}

static float SegLen(const float m[BONE_NB][12], int s, int a, int b)
{
    float dx = m[s + a][3] - m[s + b][3];
    float dy = m[s + a][7] - m[s + b][7];
    float dz = m[s + a][11] - m[s + b][11];
    return sqrtf(dx * dx + dy * dy + dz * dz);
}

static bool SkelSane(const float m[BONE_NB][12], int s)
{
    if (s < 0 || s + 32 >= BONE_NB) return false;
    float head = m[s + 12][11], neck = m[s + 11][11], hip = m[s + 4][11];
    float la = m[s + 29][11], ra = m[s + 32][11];
    if (head < 35.0f || head > 70.0f) return false;
    if (!(head > neck && neck > hip)) return false;
    if (la < 0.0f || la > 10.0f || ra < 0.0f || ra > 10.0f) return false;
    if (fabsf(la - ra) > 6.0f) return false;
    if (SegLen(m, s, 12, 11) < 3.0f || SegLen(m, s, 12, 11) > 22.0f)
        return false;
    if (SegLen(m, s, 27, 28) < 12.0f || SegLen(m, s, 27, 28) > 30.0f)
        return false;
    if (SegLen(m, s, 28, 29) < 12.0f || SegLen(m, s, 28, 29) > 30.0f)
        return false;
    if (SegLen(m, s, 30, 31) < 12.0f || SegLen(m, s, 30, 31) > 30.0f)
        return false;
    if (SegLen(m, s, 31, 32) < 12.0f || SegLen(m, s, 31, 32) > 30.0f)
        return false;
    return true;
}

static float YawOf(const float m[BONE_NB][12], int s)
{
    const float* f = m[s + 12];
    float x = f[4], z = f[6];
    if (fabsf(x) < 1e-6f && fabsf(z) < 1e-6f) {
        f = m[s + 4];
        x = f[4]; z = f[6];
    }
    float a = atan2f(z, x) * 180.0f / 3.14159265f;
    if (a < 0.0f) a += 360.0f;
    return a;
}

static const unsigned long long kReqMagic = 0x31304452ULL;   /* 'RD01' */

/* 批量读驱动：一次请求里塞多段，返回每段是否读到 */
/* ================= IOCTL 快速通道 =================
 * 文件通道（sc_req.tmp -> sc_req.txt 轮询）单次往返 1~3ms（轮询已降到 1ms）；
 * IOCTL 直达驱动分发，往返约 0.05~0.2ms。
 * 设备由驱动在 shellcode 版本 3（-scv 3 -drvn mdump）下创建；
 * 打不开就自动退回文件通道，两条路行为一致。
 */

#define MDIO_MAGIC 0x4F49444DUL
#define MDIO_MAXOP 64
#define MDIO_CTL   0x222044UL

#pragma pack(push, 1)
struct MdIoReq {
    unsigned long long magic_count;   /* 低32=MAGIC 高32=Count */
    unsigned len[MDIO_MAXOP];
    unsigned long long addr[MDIO_MAXOP];
};
struct MdIoResp {
    unsigned magic;
    unsigned count;
    unsigned got[MDIO_MAXOP];
};
#pragma pack(pop)

static HANDLE g_ctl = INVALID_HANDLE_VALUE;
static bool   g_ctlTried = false;

static HANDLE CtlHandle()
{
    if (!g_ctlTried) {
        g_ctlTried = true;
        /* 设备名带代号（驱动侧 \.\mdumpctlNN），从高到低探一遍；
         * 兼容旧的无后缀名。 */
        wchar_t path[64];
        for (int g = 60; g >= 30 && g_ctl == INVALID_HANDLE_VALUE; g--) {
            swprintf_s(path, L"\\\\.\\mdumpctl%d", g);
            g_ctl = CreateFileW(path, GENERIC_READ | GENERIC_WRITE, 0, nullptr,
                                OPEN_EXISTING, 0, nullptr);
            if (g_ctl != INVALID_HANDLE_VALUE) {
                Log("ioctl device: open (%d)", g);
                break;
            }
        }
        if (g_ctl == INVALID_HANDLE_VALUE) {
            g_ctl = CreateFileW(L"\\\\.\\mdumpctl",
                                GENERIC_READ | GENERIC_WRITE, 0, nullptr,
                                OPEN_EXISTING, 0, nullptr);
            Log("ioctl device: %s",
                (g_ctl == INVALID_HANDLE_VALUE) ? "unavailable" : "open (plain)");
        }
    }
    return g_ctl;
}

static bool DrvBatchIO(const unsigned long long* addrs, const unsigned* lens,
                       int n, BYTE* const* outs, unsigned* got)
{
    HANDLE h = CtlHandle();
    if (h == INVALID_HANDLE_VALUE) return false;

    static MdIoReq  req;
    /* 出缓冲要能装下一次骨骼扫描块（BONE_CHUNK=0x40000）加上其余小读，
     * 之前 0x40000 不够，导致每次 IOCTL 都失败退回慢的文件通道。 */
    static BYTE     outBuf[8 + 4 * MDIO_MAXOP + 0x100000];
    MdIoResp* resp = (MdIoResp*)outBuf;
    BYTE*     data = outBuf + sizeof(MdIoResp);
    int done = 0;

    while (done < n) {
        int cnt = n - done;
        if (cnt > MDIO_MAXOP) cnt = MDIO_MAXOP;

        /* 按数据量分片：一条大读（骨骼块）单独走，其余小读凑一批 */
        size_t need = 0;
        int    cnt2 = 0;
        for (int i = 0; i < cnt; i++) {
            size_t l = lens[done + i];
            if (cnt2 > 0 && need + l > sizeof(outBuf) - sizeof(MdIoResp)) break;
            if (l > sizeof(outBuf) - sizeof(MdIoResp)) return false;
            req.addr[cnt2] = addrs[done + i];
            req.len[cnt2] = (unsigned)l;
            need += l;
            cnt2++;
        }
        cnt = cnt2;
        req.magic_count = ((unsigned long long)(unsigned)cnt << 32) | MDIO_MAGIC;

        DWORD ret = 0;
        if (!DeviceIoControl(h, MDIO_CTL, &req, sizeof(req), outBuf,
                             (DWORD)(sizeof(MdIoResp) + need), &ret, nullptr))
            return false;
        if (ret < sizeof(MdIoResp) || resp->magic != MDIO_MAGIC) return false;

        size_t off = 0;
        for (int i = 0; i < cnt; i++) {
            unsigned g = resp->got[i];
            if (g > lens[done + i]) g = lens[done + i];
            got[done + i] = g;
            if (g && outs[done + i]) memcpy(outs[done + i], data + off, g);
            off += g;
        }
        done += cnt;
    }
    return true;
}

static bool DrvBatch(const unsigned long long* addrs, const unsigned* lens,
                     int n, BYTE* const* outs, unsigned* got)
{
    if (n <= 0 || n > 128) return false;
    if (DrvBatchIO(addrs, lens, n, outs, got)) return true;
    char req[8192];
    int w = sprintf_s(req, "rdm %d", n);
    for (int i = 0; i < n; i++)
        w += sprintf_s(req + w, sizeof(req) - w, " %llX %u", addrs[i], lens[i]);
    strcat_s(req, "\r\n");

    for (int attempt = 0; attempt < 40; attempt++) {
        HANDLE h = CreateFileA("C:\\ProgramData\\sc_req.tmp", GENERIC_WRITE,
                               0, nullptr, CREATE_ALWAYS,
                               FILE_ATTRIBUTE_NORMAL, nullptr);
        if (h == INVALID_HANDLE_VALUE) { Sleep(2); continue; }
        DWORD wr = 0;
        WriteFile(h, req, (DWORD)strlen(req), &wr, nullptr);
        CloseHandle(h);
        if (!MoveFileExA("C:\\ProgramData\\sc_req.tmp",
                         "C:\\ProgramData\\sc_req.txt",
                         MOVEFILE_REPLACE_EXISTING)) {
            Sleep(2);
            continue;
        }
        break;
    }

    for (int t = 0; t < 300; t++) {
        HANDLE r = CreateFileA("C:\\ProgramData\\sc_rd.bin", GENERIC_READ,
                               FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr,
                               OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
        if (r == INVALID_HANDLE_VALUE) { Sleep(1); continue; }
        DWORD sz = GetFileSize(r, nullptr);
        if (sz < 8) { CloseHandle(r); Sleep(1); continue; }
        BYTE* buf = (BYTE*)malloc(sz);
        DWORD rd = 0;
        if (buf) ReadFile(r, buf, sz, &rd, nullptr);
        CloseHandle(r);
        if (!buf) return false;
        unsigned magic = 0, cnt = 0;
        if (rd >= 8) { memcpy(&magic, buf, 4); memcpy(&cnt, buf + 4, 4); }
        if (magic == (unsigned)kReqMagic && (int)cnt == n) {
            size_t pos = 8;
            bool ok = true;
            for (int i = 0; i < n; i++) {
                if (pos + 4 > rd) { ok = false; break; }
                unsigned seg = 0;
                memcpy(&seg, buf + pos, 4);
                pos += 4;
                if (pos + seg > rd) { ok = false; break; }
                got[i] = seg;
                if (seg && outs[i] && seg <= lens[i])
                    memcpy(outs[i], buf + pos, seg);
                pos += seg;
            }
            free(buf);
            if (ok) return true;
        } else {
            free(buf);
        }
        Sleep(1);
    }
    return false;
}
/* 扫描一块内存，找出其中的骨骼数组（连续段 + 对齐偏移 + 几何自检） */
static void ScanBlock(const BYTE* buf, unsigned len, unsigned long long base)
{
    int n = (int)(len / BONE_STEPS);
    if (n <= 0) return;
    static char ok[8192];
    if (n > (int)sizeof(ok)) n = (int)sizeof(ok);
    for (int i = 0; i < n; i++)
        ok[i] = MatOK((const float*)(buf + (size_t)i * BONE_STEPS)) ? 1 : 0;

    int i = 0;
    while (i < n) {
        if (!ok[i]) { i++; continue; }
        int j = i;
        while (j < n && ok[j]) j++;
        if (j - i >= BONE_NB) {
            for (int k = 0; k + BONE_NB <= j - i; k++) {
                static float m[BONE_NB][12];
                memcpy(m, buf + (size_t)(i + k) * BONE_STEPS, sizeof(m));
                int s = FitShift(m);
                if (s == -99) continue;
                if (!SkelSane(m, s)) break;
                float y = YawOf(m, s);
                if (y == y) {
                    unsigned long long addr = base +
                        (unsigned long long)(i + k + s) * BONE_STEPS;
                    LONG cnt = g_boneArrN;
                    bool dup = false;
                    for (int q = 0; q < cnt && q < BONE_MAXARR; q++)
                        if (g_boneArr[q].addr == addr) { dup = true; break; }
                    if (!dup && cnt < BONE_MAXARR) {
                        g_boneArr[cnt].addr = addr;
                        g_boneArr[cnt].yaw = y;
                        InterlockedIncrement(&g_boneArrN);
                    }
                }
                break;
            }
        }
        i = j;
    }
}

/* 内置喂骨器线程：每轮一次驱动往返，携带扫描块 + yaw + 护甲 + 候选数组 */
static DWORD WINAPI BoneThread(LPVOID)
{
    Log("bone thread start");
    BYTE* chunk = (BYTE*)malloc(BONE_CHUNK);
    if (!chunk) return 0;
    static BYTE arrBuf[4][BONE_STEPS * BONE_NB];
    static unsigned long long pendArr[4] = { 0, 0, 0, 0 };
    static unsigned long long pendEnt[4] = { 0, 0, 0, 0 };
    static int pendN = 0;
    static BYTE yawBuf[BONE_MAXPLAYER][16];
    static BYTE shBuf[BONE_MAXPLAYER][8];
    /* 渲染矩阵槽：指针缓存 + 每实体 4 个候选槽 */
    static unsigned long long ptrCache[BONE_MAXPLAYER] = { 0 };
    static BYTE ptrBuf[BONE_MAXPLAYER][8];
    static BYTE slotBuf[BONE_MAXPLAYER][4][48];
    /* KDU 的候选槽：0x140/0x190/0x1E0/0x230/0x320/0x370/0x3C0，
     * 加上我们实测对假人有效的 0x5F0、对玩家有效的 0xA0、以及 0x820。 */
    static const unsigned kCand[9] = { 0xA0, 0x140, 0x190, 0x1E0, 0x230,
                                       0x320, 0x370, 0x3C0, 0x5F0 };
    static BYTE pickBuf[BONE_MAXPLAYER][9][48];

    /* 渲染矩阵状态：全部按 Inst 键控（实体列表顺序每轮会变，按下标会错位） */
    struct RmEnt {
        unsigned long long inst;
        unsigned long long ptr;
        int      slotIdx;    /* 已定型的槽（-1 = 还没定） */
        float    anchor;     /* 模型根 -> 脚底的 z 偏移 */
        unsigned char hasAnchor;
        unsigned lastTick;   /* 最后一次见到的 tick，用于回收 */
        /* 槽位健康度：检测冻结 + 重选 */
        float    lastX, lastY, lastZ;   /* 上一次该槽的平移 */
        float    shmLastX, shmLastY, shmLastZ;  /* 上一次 shm 坐标（判实体是否在动） */
        unsigned frozenTicks;           /* 连续多少轮平移没变（约 0.5s 触发重选） */
        unsigned char slotPicked;       /* 本轮是否刚重选过 */
    };
    static RmEnt  rm[SHM_MAXENT];
    static RmEnt* map[BONE_MAXPLAYER];

    static unsigned long long g_viewObj = 0;
    static unsigned long long g_modBase = 0;
    static BYTE  tanBuf[8];
    static int   lootBuf[LOOT_MAX];
    static unsigned long long modelPtrBuf[LOOT_MAX];
    int tick = 0;

    while (g_running) {
        unsigned long long eInst[BONE_MAXPLAYER];
        float eX[BONE_MAXPLAYER], eY[BONE_MAXPLAYER], eZ[BONE_MAXPLAYER];
        int ne = 0;
        if (g_shm && !g_shmBad) {
            LONG s0 = g_shm->Seq;
            if (!(s0 & 1)) {
                unsigned cnt = g_shm->Count;
                if (cnt > SHM_MAXENT) cnt = SHM_MAXENT;
                for (unsigned i = 0; i < cnt && ne < BONE_MAXPLAYER; i++) {
                    const SHM_ENT& e = g_shm->Ent[i];
                    if (e.Kind != 0 || e.Hp <= 0) continue;
                    eInst[ne] = e.Inst; eX[ne] = e.X; eY[ne] = e.Y;
                    eZ[ne] = e.Z; ne++;
                }
            }
        }
        if (ne == 0) { Sleep(50); continue; }

        unsigned long long addrs[1 + 7 * BONE_MAXPLAYER + 4];
        unsigned lens[1 + 7 * BONE_MAXPLAYER + 4];
        BYTE* outs[1 + 7 * BONE_MAXPLAYER + 4];
        unsigned got[1 + 7 * BONE_MAXPLAYER + 4];
        int nop = 0;

        unsigned long long lo = kScanWin[g_scanWin][0];
        unsigned long long hi = kScanWin[g_scanWin][1];
        if (g_scanAddr + BONE_CHUNK > hi) {
            g_scanWin = (g_scanWin + 1) % 2;
            g_scanAddr = kScanWin[g_scanWin][0];
            lo = kScanWin[g_scanWin][0];
            hi = kScanWin[g_scanWin][1];
        }
        unsigned clen = (unsigned)(hi - g_scanAddr);
        if (clen > BONE_CHUNK) clen = BONE_CHUNK;
        if (clen < 0x2000) { Sleep(5); continue; }
        /* 坐标小块每轮都读；256KB 的扫描块每 4 轮才带一次，
         * 这样坐标刷新可以跑到 40~60Hz，而大块扫描仍然被摊薄。 */
        tick++;
        bool doScan = ((tick % 6) == 0);
        if (doScan) {
            addrs[nop] = g_scanAddr; lens[nop] = clen; outs[nop] = chunk;
            nop++;
        }

        for (int i = 0; i < ne; i++) {
            addrs[nop] = eInst[i] + 0x390; lens[nop] = 12;
            outs[nop] = yawBuf[i]; nop++;
            addrs[nop] = eInst[i] + 0x18C; lens[nop] = 8;
            outs[nop] = shBuf[i]; nop++;
        }
        int rmUsed = 0;
        /* 回收长时间没出现的实体占位：否则实体一局内不断刷新会把表占满，
         * 新实体分配不到状态 -> 拿不到渲染矩阵 -> 退回低频坐标
         * （这正是「开局正常、打一会儿越来越慢」的成因）。 */
        for (int k = 0; k < SHM_MAXENT; k++) {
            if (rm[k].inst && (unsigned)tick - rm[k].lastTick > 400)
                rm[k].inst = 0;
        }
        for (int i = 0; i < BONE_MAXPLAYER; i++) map[i] = nullptr;
        for (int i = 0; i < ne; i++) {
            RmEnt* e2 = nullptr;
            for (int k = 0; k < SHM_MAXENT; k++) {
                if (rm[k].inst == eInst[i]) {
                    e2 = &rm[k];
                    e2->lastTick = (unsigned)tick;
                    break;
                }
            }
            if (!e2) {
                for (int k = 0; k < SHM_MAXENT; k++) {
                    if (rm[k].inst == 0) {
                        rm[k].inst = eInst[i];
                        rm[k].ptr = 0;
                        rm[k].slotIdx = -1;
                        rm[k].anchor = 0;
                        rm[k].hasAnchor = 0;
                        rm[k].lastX = rm[k].lastY = rm[k].lastZ = 0.0f;
                        rm[k].shmLastX = rm[k].shmLastY = rm[k].shmLastZ = 0.0f;
                        rm[k].frozenTicks = 0;
                        rm[k].slotPicked = 0;
                        rm[k].lastTick = (unsigned)tick;
                        e2 = &rm[k];
                        break;
                    }
                }
            }
            map[i] = e2;
            if (e2) rmUsed++;
        }

        /* ---------- 渲染矩阵坐标（照 KDU：每实体一个固定槽）----------
         * KDU 的读链只有两跳：*(ent+0xF88) -> +off 读 48 字节 -> 平移 {m[3],m[7],m[11]}
         * off 在开局定一次就固定，之后每轮只读它，不做每帧比较、不搞状态机。
         * 这里同样：实体首次出现时把 9 个候选槽各读一次，选「离 shm 身体坐标最近」
         * 的那个固定下来；此后每轮只读它。
         */
        /* ---- 每 120 tick 刷新一次实时 FOV ---- */
        if ((tick % 20) == 0) {
            if (!g_modBase) {
                /* 驱动把模块基址写在 kmaplog 的 feed scan 行里 */
                HANDLE hf = CreateFileA("C:\\ProgramData\\kmaplog.txt",
                                        GENERIC_READ,
                                        FILE_SHARE_READ | FILE_SHARE_WRITE,
                                        nullptr, OPEN_EXISTING,
                                        FILE_ATTRIBUTE_NORMAL, nullptr);
                if (hf != INVALID_HANDLE_VALUE) {
                    char buf[8192];
                    DWORD got2 = 0;
                    SetFilePointer(hf, -4000, nullptr, FILE_END);
                    if (ReadFile(hf, buf, sizeof(buf) - 1, &got2, nullptr) && got2) {
                        buf[got2] = 0;
                        char* p2 = buf;
                        char* lastMb = nullptr;
                        while ((p2 = strstr(p2, "mb=0x")) != nullptr) {
                            lastMb = p2 + 5;
                            p2 += 5;
                        }
                        if (lastMb) g_modBase = _strtoui64(lastMb, nullptr, 16);
                    }
                    CloseHandle(hf);
                }
            }
            if (g_modBase) {
                if (!g_viewObj) {
                    unsigned long long a2[1] = { g_modBase + 0x5269E40 };
                    unsigned l2[1] = { 8 };
                    BYTE* o2[1] = { (BYTE*)&g_viewObj };
                    unsigned g2[1] = { 0 };
                    if (DrvBatch(a2, l2, 1, o2, g2) && g2[0] >= 8) {
                        if (g_viewObj < 0x10000ULL ||
                            g_viewObj >= 0x0000800000000000ULL)
                            g_viewObj = 0;
                    }
                }
            }
        }

        /* 单独收集物资实体，用于读物品 id */
        unsigned long long lootInst[LOOT_MAX];
        int nl = 0;
        if (g_shm && !g_shmBad) {
            unsigned cnt2 = g_shm->Count;
            if (cnt2 > SHM_MAXENT) cnt2 = SHM_MAXENT;
            for (unsigned i2 = 0; i2 < cnt2 && nl < LOOT_MAX; i2++) {
                const SHM_ENT& e2 = g_shm->Ent[i2];
                /* kind=1：地图道具，靠模型路径分类。
                 * kind=0 且 hp<=0：疑似玩家死亡箱（保留 player 类名、血量 0、
                 * 模型 pilot_medium_empty）。 */
                if (e2.Kind != 1 && !(e2.Kind == 0 && e2.Hp <= 0)) continue;
                lootInst[nl++] = e2.Inst;
            }
        }

        int base = 0;
        int tanIdx = -1;
        int lootIdx = -1;
        int modelIdx = -1;
        {
            int pBase = nop;
            bool refreshPtr = false;
            for (int i = 0; i < ne; i++) {
                RmEnt* R = map[i];
                if (!R || R->ptr == 0) { refreshPtr = true; break; }
            }
            if (refreshPtr) {
                for (int i = 0; i < ne; i++) {
                    addrs[nop] = eInst[i] + 0xF88;
                    lens[nop] = 8;
                    outs[nop] = ptrBuf[i];
                    nop++;
                }
            }

            int sBase = nop;
            static int slotReq[256][9];   /* 实体 i 的槽 sl 对应的请求下标，-1=未请求 */
            for (int i = 0; i < 256; i++)
                for (int j = 0; j < 9; j++) slotReq[i][j] = -1;
            for (int i = 0; i < ne; i++) {
                RmEnt* R = map[i];
                unsigned long long p2 = R ? R->ptr : 0;
                bool okp = (p2 > 0x10000ULL && p2 < 0x0000800000000000ULL);
                for (int sl = 0; sl < 9; sl++) {
                    bool want = okp && (R->slotIdx < 0 || sl == R->slotIdx);
                    if (!want) continue;
                    /* 只发真实要读的槽；不往请求里塞 len=0 的空操作
                     * （驱动的 MultiRead 遇到 len==0 会 break，后面整批丢）。 */
                    slotReq[i][sl] = nop;
                    addrs[nop] = p2 + kCand[sl];
                    lens[nop] = 48;
                    outs[nop] = pickBuf[i][sl];
                    nop++;
                }
            }
            int slotEnd = nop;   /* 槽位请求区结束下标（不要用 sBase + i*9 了） */

            /* 物资：每轮读 id(4B) 与模型指针(8B) */
            if (nl > 0) {
                lootIdx = nop;
                for (int k3 = 0; k3 < nl; k3++) {
                    addrs[nop] = lootInst[k3] + 0x15D4;
                    lens[nop] = 4;
                    outs[nop] = (BYTE*)&lootBuf[k3];
                    nop++;
                }
                modelIdx = nop;
                for (int k3 = 0; k3 < nl; k3++) {
                    addrs[nop] = lootInst[k3] + 0x30;
                    lens[nop] = 8;
                    outs[nop] = (BYTE*)&modelPtrBuf[k3];
                    nop++;
                }
            }

            /* 实时 FOV：每轮读一次（8 字节，成本可忽略），开镜过渡也能跟上 */
            tanIdx = -1;
            if (g_viewObj) {
                tanIdx = nop;
                addrs[nop] = g_viewObj + 0xD0;
                lens[nop] = 8;
                outs[nop] = tanBuf;
                nop++;
            }

            /* 候选骨骼数组（每轮最多 4 份） */
            base = nop;
            for (int k2 = 0; k2 < pendN; k2++) {
                addrs[nop] = pendArr[k2];
                lens[nop] = BONE_STEPS * BONE_NB;
                outs[nop] = arrBuf[k2];
                nop++;
            }

            if (!DrvBatch(addrs, lens, nop, outs, got)) { Sleep(20); continue; }
            {
                DWORD nowR = GetTickCount();
                if ((tick % 200) == 0) {
                    unsigned long long p0 = 0;
                    if (got[pBase] >= 8) memcpy(&p0, ptrBuf[0], 8);
                    Log("rmdbg tick=%d ne=%d nop=%d refreshPtr=%d pBase=%d gotp0=%u ptr0=0x%llX "
                        "slot0=%d",
                        tick, ne, nop, (int)refreshPtr, pBase,
                        pBase < nop ? got[pBase] : 0u, p0,
                        map[0] ? map[0]->slotIdx : -9);
                }
                /* 指针缓存 */
                if (refreshPtr) {
                    for (int i = 0; i < ne; i++) {
                        RmEnt* R = map[i];
                        if (!R) continue;
                        if (got[pBase + i] >= 8) {
                            unsigned long long q;
                            memcpy(&q, ptrBuf[i], 8);
                            R->ptr = (q > 0x10000ULL &&
                                      q < 0x0000800000000000ULL) ? q : 0;
                        }
                    }
                }
                for (int i = 0; i < ne; i++) {
                    RmEnt* R = map[i];
                    if (!R) continue;
                    if (R->ptr == 0) continue;

                    float bx = 0, by = 0, bz = 0;
                    int   pick = -1;

                    if (R->slotIdx < 0) {
                        /* 首次定型：9 个候选里选离 shm 最近的 */
                        float bestD = 1e9f;
                        for (int sl = 0; sl < 9; sl++) {
                            if ((slotReq[i][sl] >= 0 ? got[slotReq[i][sl]] : 0u) < 48) continue;
                            float f[12];
                            memcpy(f, pickBuf[i][sl], 48);
                            float n0 = sqrtf(f[0]*f[0] + f[1]*f[1] + f[2]*f[2]);
                            float n1 = sqrtf(f[4]*f[4] + f[5]*f[5] + f[6]*f[6]);
                            if (n0 < 0.85f || n0 > 1.15f ||
                                n1 < 0.85f || n1 > 1.15f) continue;
                            float x = f[3], y = f[7], z = f[11];
                            if (!(x == x && y == y && z == z)) continue;
                            if (fabsf(x) > 40000.0f || fabsf(y) > 40000.0f ||
                                fabsf(z) > 8000.0f) continue;
                            if (fabsf(x) < 1.0f && fabsf(y) < 1.0f) continue;
                            float ddx = x - eX[i], ddy = y - eY[i];
                            float d2 = ddx * ddx + ddy * ddy;
                            if (d2 < bestD) { bestD = d2; pick = sl; bx = x; by = y; bz = z; }
                        }
                        if (pick < 0 || bestD > 800.0f * 800.0f) {
                            InterlockedIncrement(&g_rmMiss);
                            continue;
                        }
                        R->slotIdx = pick;
                    } else {
                        /* 已定型：只看这一个槽；但若连续多轮平移不变，
                         * 视为视锥剔除/槽位失效 → 重新扫 9 槽挑一个好槽。 */
                        bool needReselect = false;
                        /* 冻结判据：只有「矩阵不动」而「shm 坐标在动」才算
                         * 视锥剔除/槽位失效；shm 也不动 = 实体本来静止，不重选。 */
                        bool shmMoving = (fabsf(eX[i] - R->shmLastX) > 0.05f ||
                                          fabsf(eY[i] - R->shmLastY) > 0.05f ||
                                          fabsf(eZ[i] - R->shmLastZ) > 0.05f);
                        R->shmLastX = eX[i]; R->shmLastY = eY[i]; R->shmLastZ = eZ[i];
                        if ((slotReq[i][R->slotIdx] >= 0 ? got[slotReq[i][R->slotIdx]] : 0u) < 48) {
                            needReselect = true;
                        } else {
                            float f[12];
                            memcpy(f, pickBuf[i][R->slotIdx], 48);
                            bx = f[3]; by = f[7]; bz = f[11];
                            if (!(bx == bx && by == by && bz == bz)) {
                                needReselect = true;
                            } else if (fabsf(bx) > 40000.0f || fabsf(by) > 40000.0f ||
                                       fabsf(bz) > 8000.0f) {
                                needReselect = true;
                            } else if (fabsf(bx) < 1.0f && fabsf(by) < 1.0f) {
                                needReselect = true;
                            } else {
                                /* 冻结检测：平移有没有变（阈值 0.01） */
                                float dx = bx - R->lastX;
                                float dy = by - R->lastY;
                                float dz = bz - R->lastZ;
                                if (dx * dx + dy * dy + dz * dz < 0.01f) {
                                    R->frozenTicks++;
                                } else {
                                    R->frozenTicks = 0;
                                }
                                R->lastX = bx; R->lastY = by; R->lastZ = bz;
                                /* 连续 30 轮 (~0.5s) 矩阵不动 且 shm 在动 → 冻结 */
                                if (R->frozenTicks >= 30 && shmMoving) {
                                    needReselect = true;
                                }
                            }
                        }

                        if (needReselect) {
                            /* 候选里选：合法矩阵 + 离 shm 最近 */
                            float bestD = 1e9f;
                            int  pick2 = -1;
                            float b2x = 0, b2y = 0, b2z = 0;
                            for (int sl = 0; sl < 9; sl++) {
                                if ((slotReq[i][sl] >= 0 ? got[slotReq[i][sl]] : 0u) < 48) continue;
                                float f[12];
                                memcpy(f, pickBuf[i][sl], 48);
                                float n0 = sqrtf(f[0]*f[0] + f[1]*f[1] + f[2]*f[2]);
                                float n1 = sqrtf(f[4]*f[4] + f[5]*f[5] + f[6]*f[6]);
                                if (n0 < 0.85f || n0 > 1.15f ||
                                    n1 < 0.85f || n1 > 1.15f) continue;
                                float x = f[3], y = f[7], z = f[11];
                                if (!(x == x && y == y && z == z)) continue;
                                if (fabsf(x) > 40000.0f || fabsf(y) > 40000.0f ||
                                    fabsf(z) > 8000.0f) continue;
                                if (fabsf(x) < 1.0f && fabsf(y) < 1.0f) continue;
                                float ddx = x - eX[i], ddy = y - eY[i];
                                float d2 = ddx * ddx + ddy * ddy;
                                if (d2 < bestD) { bestD = d2; pick2 = sl;
                                                  b2x = x; b2y = y; b2z = z; }
                            }
                            if (pick2 < 0 || bestD > 800.0f * 800.0f) {
                                InterlockedIncrement(&g_rmMiss);
                                continue;
                            }
                            R->slotIdx = pick2;
                            R->frozenTicks = 0;
                            R->lastX = b2x; R->lastY = b2y; R->lastZ = b2z;
                            bx = b2x; by = b2y; bz = b2z;
                            InterlockedIncrement(&g_rmReselect);
                        } else {
                            /* 仍然用当前槽的值（已在上面读出） */
                        }
                    }

                    /* 锚点：矩阵原点是模型根，比脚底高 40~50 单位，用 shm 的 z 校正 */
                    float dzA = eZ[i] - bz;
                    if (fabsf(dzA) < 200.0f) {
                        if (R->hasAnchor) R->anchor = R->anchor * 0.9f + dzA * 0.1f;
                        else { R->anchor = dzA; R->hasAnchor = 1; }
                    }
                    float zOut = bz + (R->hasAnchor ? R->anchor : 0.0f);

                    int slot = -1;
                    for (int k = 0; k < SHM_MAXENT; k++) {
                        if (g_arenaPos[k].valid && g_arenaPos[k].inst == eInst[i]) {
                            slot = k; break;
                        }
                    }
                    if (slot < 0) {
                        slot = g_arenaNext;
                        g_arenaNext = (g_arenaNext + 1) % SHM_MAXENT;
                    }
                    /* 先取旧值与旧时刻，算出速度（用于外推） */
                    float ovx = 0, ovy = 0, ovz = 0;
                    DWORD oldT = 0;
                    {
                        AcquireSRWLockShared(&g_arenaLock);
                        if (g_arenaPos[slot].valid &&
                            g_arenaPos[slot].inst == eInst[i]) {
                            oldT = g_arenaPos[slot].tMs;
                            if (nowR > oldT) {
                                float dt = (float)(nowR - oldT) / 1000.0f;
                                if (dt > 0.004f && dt < 0.5f) {
                                    float k = 1.0f / dt;
                                    float nx = (bx - g_arenaPos[slot].x) * k;
                                    float ny = (by - g_arenaPos[slot].y) * k;
                                    float nz = (zOut - g_arenaPos[slot].z) * k;
                                    /* 限幅：避免瞬移造成速度爆炸（>1200 单位/秒 视为无效） */
                                    if (nx * nx + ny * ny < 1200.0f * 1200.0f) {
                                        /* EMA 平滑：单次采样噪声会让框微抖 */
                                        static float evx = 0, evy = 0, evz = 0;
                                        static unsigned long long eInst2 = 0;
                                        if (eInst2 != eInst[i]) {
                                            eInst2 = eInst[i];
                                            evx = nx; evy = ny; evz = nz;
                                        } else {
                                            evx = evx * 0.6f + nx * 0.4f;
                                            evy = evy * 0.6f + ny * 0.4f;
                                            evz = evz * 0.6f + nz * 0.4f;
                                        }
                                        ovx = evx; ovy = evy; ovz = evz;
                                    }
                                }
                            }
                        }
                        ReleaseSRWLockShared(&g_arenaLock);
                    }

                    AcquireSRWLockExclusive(&g_arenaLock);
                    g_arenaPos[slot].inst = eInst[i];
                    g_arenaPos[slot].x = bx;
                    g_arenaPos[slot].y = by;
                    g_arenaPos[slot].z = zOut;
                    g_arenaPos[slot].vx = ovx;
                    g_arenaPos[slot].vy = ovy;
                    g_arenaPos[slot].vz = ovz;
                    g_arenaPos[slot].tMs = nowR;
                    g_arenaPos[slot].valid = 1;
                    ReleaseSRWLockExclusive(&g_arenaLock);
                    InterlockedIncrement(&g_arenaHits);
                    InterlockedIncrement(&g_rmOk);
                }
            }
        }

        if (lootIdx >= 0) {
            DWORD nowL = GetTickCount();
            for (int k3 = 0; k3 < nl && k3 < LOOT_MAX; k3++) {
                if (got[lootIdx + k3] < 4) continue;
                int slot = -1;
                for (int q = 0; q < LOOT_MAX; q++) {
                    if (g_lootId[q].valid && g_lootId[q].inst == lootInst[k3]) {
                        slot = q; break;
                    }
                }
                if (slot < 0) {
                    slot = g_lootNext;
                    g_lootNext = (g_lootNext + 1) % LOOT_MAX;
                }
                g_lootId[slot].inst = lootInst[k3];
                g_lootId[slot].id = lootBuf[k3];
                g_lootId[slot].tMs = nowL;
                g_lootId[slot].valid = 1;

                /* 模型分类：缓存命中直接用；新指针同步读一次路径 */
                g_lootId[slot].cls = 0;
                if (modelIdx >= 0 && got[modelIdx + k3] >= 8) {
                    unsigned long long mp = modelPtrBuf[k3];
                    if (mp > 0x10000ULL && mp < 0x0000800000000000ULL) {
                        int need = 0;
                        int c = ModelClassOf(mp, &need);
                        if (c == 0 && need) {
                            char path[96];
                            RtlZeroMemory(path, sizeof(path));
                            unsigned long long a4[1] = { mp };
                            unsigned l4[1] = { 95 };
                            BYTE* o4[1] = { (BYTE*)path };
                            unsigned g4[1] = { 0 };
                            if (DrvBatch(a4, l4, 1, o4, g4) && g4[0] > 0) {
                                path[g4[0] < 95 ? g4[0] : 95] = 0;
                                for (int z3 = 0; z3 < 95 && path[z3]; z3++)
                                    if (path[z3] < 32 || path[z3] > 126)
                                        path[z3] = 0;
                                c = ClassifyModelPath(path);
                                ModelClassAdd(mp, c);
                            }
                        }
                        g_lootId[slot].cls = c;
                    }
                }
            }
            g_lootN = nl;
            g_lootGathered = nl;
            {
                LONG c1 = 0;
                for (int q = 0; q < LOOT_MAX; q++)
                    if (g_lootId[q].valid && g_lootId[q].cls == 1) c1++;
                g_lootCls1 = c1;
            }
        }

        if (tanIdx >= 0 && got[tanIdx] >= 8) {
            float tv;
            memcpy(&tv, tanBuf, 4);
            if (tv > 0.05f && tv < 8.0f) {
                LONG bits;
                memcpy(&bits, &tv, 4);
                g_tanHRaw = bits;
                g_tanHTick = (LONG)GetTickCount();
            }
        }

        int b0 = doScan ? 1 : 0;
        float eyaw[BONE_MAXPLAYER];
        for (int i = 0; i < ne; i++) {
            eyaw[i] = -1.0f;
            if (got[b0 + i * 2] >= 12) {
                float v[3];
                memcpy(v, yawBuf[i], 12);
                if (v[1] == v[1] && fabsf(v[1]) < 1e4f) eyaw[i] = v[1];
            }
        }

        /* 上一轮的匹配：把读到的数组算成关节 */
        BoneOut out[BONE_MAXPLAYER];
        int no = 0;

        /* 先给每具身体发一条（护甲与骨骼独立）：没有骨骼也要有护甲 */
        for (int i = 0; i < ne && no < BONE_MAXPLAYER; i++) {
            BoneOut& o = out[no++];
            o.inst = eInst[i];
            o.valid = false;
            o.radius = 0.0f;
            o.shield = 0;
            o.shieldMax = 0;
            if (got[b0 + 1 + i * 2] >= 8) memcpy(&o.shield, shBuf[i], 8);
        }

        for (int k = 0; k < pendN; k++) {
            if (!got[base + k] || got[base + k] < BONE_STEPS * BONE_NB)
                continue;
            const float (*m)[12] = (const float(*)[12])arrBuf[k];
            int s = FitShift(m);
            if (s == -99 || !SkelSane(m, s)) continue;
            int ei = -1, oi = -1;
            for (int i = 0; i < ne; i++)
                if (eInst[i] == pendEnt[k]) { ei = i; break; }
            for (int i = 0; i < no; i++)
                if (out[i].inst == pendEnt[k]) { oi = i; break; }
            if (ei < 0 || oi < 0) continue;
            BoneOut& o = out[oi];
            o.valid = true;
            for (int j = 0; j < BONE_JOINTS; j++) {
                int idx = s + kJointIdx[j];
                o.p[j][0] = eX[ei] + m[idx][3];
                o.p[j][1] = eY[ei] + m[idx][7];
                o.p[j][2] = eZ[ei] + m[idx][11];
            }
            float headz = m[s + kJointIdx[0]][11];
            float topz = headz;
            for (int i = 0; i < BONE_NB; i++)
                if (m[i][11] > topz) topz = m[i][11];
            float rr2 = topz - headz;
            if (rr2 < 3.0f) rr2 = 3.0f;
            if (rr2 > 9.0f) rr2 = 9.0f;
            o.radius = rr2;
        }
        if (pendN > 0 || no > 0) {
            AcquireSRWLockExclusive(&g_boneLock);
            memcpy(g_boneOut, out, sizeof(BoneOut) * no);
            InterlockedExchange(&g_boneOutN, no);
            ReleaseSRWLockExclusive(&g_boneLock);
        }

        /* 本轮重新匹配：yaw 最近且 1:1 */
        {
            LONG cnt = g_boneArrN;
            char usedE[BONE_MAXPLAYER] = { 0 };
            char usedA[BONE_MAXARR] = { 0 };
            int pn = 0;
            for (int round = 0; round < 4 && pn < 4; round++) {
                float bestD = 1e9f; int bi = -1, bj = -1;
                for (int i = 0; i < ne; i++) {
                    if (usedE[i] || eyaw[i] < 0.0f) continue;
                    for (int j = 0; j < cnt && j < BONE_MAXARR; j++) {
                        if (usedA[j]) continue;
                        float d = fabsf(fmodf(g_boneArr[j].yaw - eyaw[i] + 540.0f,
                                              360.0f) - 180.0f);
                        if (d < bestD) { bestD = d; bi = i; bj = j; }
                    }
                }
                if (bi < 0 || bestD > 8.0f) break;
                usedE[bi] = 1; usedA[bj] = 1;
                pendArr[pn] = g_boneArr[bj].addr;
                pendEnt[pn] = eInst[bi];
                pn++;
            }
            pendN = pn;
        }

        InterlockedIncrement(&g_boneFrames);
        /* 扫描节流：每个请求都是 256KB 的堆拷贝，跑满会把驱动推送线程挤住，
         * 直接表现就是手雷抬角卡顿（实测推送掉到 0~1Hz）。
         * 瞄准期间（Shift+左键）完全暂停扫描，保证 125Hz 推送不被打断。
         * 另外：如果外部 nade-agent/naim 在跑（naim_status.txt 持续刷新），
         * 也把扫描放到很慢，避免和它的 findteam/feed 请求抢驱动。 */
        {
            bool aiming = ((GetAsyncKeyState(VK_SHIFT) & 0x8000) != 0) &&
                          ((GetAsyncKeyState(VK_LBUTTON) & 0x8000) != 0);
            bool agentRunning = false;
            {
                WIN32_FILE_ATTRIBUTE_DATA fa;
                if (GetFileAttributesExA("C:\\ProgramData\\naim_status.txt",
                                         GetFileExInfoStandard, &fa)) {
                    LARGE_INTEGER t, now;
                    t.LowPart = fa.ftLastWriteTime.dwLowDateTime;
                    t.HighPart = (LONG)fa.ftLastWriteTime.dwHighDateTime;
                    GetSystemTimeAsFileTime((FILETIME*)&now);
                    unsigned long long age = (unsigned long long)
                        (now.QuadPart - t.QuadPart) / 10000000ULL;
                    if (age < 5ULL) agentRunning = true;
                }
            }
            /* 坐标采样要追上游戏的帧率：游戏 60~140fps，64 帧/秒会漏掉一半。
             * 非扫描轮不做睡眠（只靠 IOCTL 自身节流），扫描轮让出一点。 */
            DWORD wait = doScan ? 24 : 1;
            if (!g_boneScan) wait = 200;
            else if (aiming) wait = 60;
            else if (agentRunning) wait = 80;
            /* 非扫描轮用 Sleep(0) 让出时间片（不真正睡觉），把采样率从
             * ~110Hz（Sleep(1) 的定时器粒度）提到 200Hz+，渲染帧也能跟上。
             * 扫描轮/延迟档仍然 Sleep，避免 CPU 打满。 */
            if (!doScan && !aiming && !agentRunning && g_boneScan) {
                Sleep(0);
            } else {
                Sleep(wait);
            }
        }
        {
            static DWORD lastHb = 0;
            DWORD now = GetTickCount();
            if (now - lastHb > 3000) {
                lastHb = now;
                Log("bone arr=%ld pend=%d scan=0x%llX win=%d out=%d "
                    "i0=0x%llX v=%d sh=%d/%d rm=%ld miss=%ld",
                    g_boneArrN, pendN, g_scanAddr, g_scanWin, no,
                    no > 0 ? out[0].inst : 0ULL,
                    no > 0 ? (int)out[0].valid : -1,
                    no > 0 ? out[0].shield : -1,
                    no > 0 ? out[0].shieldMax : -1,
                    (long)InterlockedExchange(&g_rmOk, 0),
                    (long)InterlockedExchange(&g_rmMiss, 0));
            }
        }
        Sleep(1);
    }
    free(chunk);
    Log("bone thread exit");
    return 0;
}

static void InjectMouseDy(int dy)
{
    INPUT in;
    ZeroMemory(&in, sizeof(in));
    in.type = INPUT_MOUSE;
    in.mi.dx = 0;
    in.mi.dy = dy;
    in.mi.dwFlags = MOUSEEVENTF_MOVE;
    SendInput(1, &in, sizeof(INPUT));
}

static DWORD WINAPI NadeThread(LPVOID)
{
    timeBeginPeriod(1);
    Log("nade thread start");
    int  lastPx = 0;
    float lastPitch = 0.0f;
    bool haveLast = false;
    int  conv = 0;

    while (g_running) {
        /* 驱动推送频率（不受是否瞄准影响）：抬角速度 = 步长 × 这个频率 */
        {
            static LONG prevSeq = 0;
            static DWORD lastMs = 0;
            static int cnt = 0;
            if (g_shm && !g_shmBad) {
                LONG s = g_shm->Seq;
                if (s != prevSeq) { cnt++; prevSeq = s; }
            }
            DWORD nowMs = GetTickCount();
            if (lastMs == 0) lastMs = nowMs;
            if (nowMs - lastMs >= 2000) {
                Log("nade feed %.1f Hz", cnt * 1000.0 /
                    (double)(nowMs - lastMs));
                lastMs = nowMs;
                cnt = 0;
            }
        }
        if (!g_nadeAuto || !g_nadePreview || !g_nadeTargetValid ||
            !g_shm || g_shmBad) {
            haveLast = false;
            Sleep(4);
            continue;
        }
        if (GetForegroundWindow() != g_game) {
            /* 失去前台立刻停手，避免把视角拖到别处 */
            haveLast = false;
            Sleep(4);
            continue;
        }

        /* 与 nade-agent.cmd 一致：必须按住 Shift + 左键才抬角，
         * 松开立即停止（naim.c 里的门控同样是 0x10 + 0x01）。 */
        bool shift = (GetAsyncKeyState(VK_SHIFT) & 0x8000) != 0;
        bool lmb   = (GetAsyncKeyState(VK_LBUTTON) & 0x8000) != 0;
        if (!(shift && lmb)) {
            if (haveLast) {
                Log("nade RELEASE");
                haveLast = false;
            }
            Sleep(4);
            continue;
        }

        LONG a = g_shm->Seq;
        if (a & 1) { YieldProcessor(); continue; }
        float cur = g_shm->Ang[0];
        if (g_shm->Seq != a) continue;

        /* 推送频率统计：抬角速度 = 每次注入步长 × 推送频率，
         * 频率被骨骼扫描挤到几 Hz 时，看起来就是「抬不到目标角度」。 */
        static LONG statSeq = 0, statCnt = 0;
        static DWORD statMs = 0;
        statCnt++;
        {
            DWORD nowMs = GetTickCount();
            if (nowMs - statMs >= 2000) {
                Log("nade feed %.1f Hz  cur=%.1f", statCnt * 1000.0 /
                    (double)(nowMs - statMs), cur);
                statMs = nowMs;
                statCnt = 0;
            }
        }
        statSeq = a;

        /* nonce 门控：只在驱动推送了新一帧视角后才注入一次。
         * 注意必须用 Seq —— 当前跑的驱动是 gen35，shm 里的 Tick 字段
         * 是 gen36 才写的，实测恒为 0，用它做门控会一次都不注入。 */
        static LONG lastSeq = 0;
        if (a == lastSeq) { Sleep(0); continue; }
        lastSeq = a;

        float target = g_nadeTargetPitch;

        if (haveLast) {
            float dp = cur - lastPitch;
            if (fabsf(dp) > 0.02f && fabsf(dp) < 60.0f) {
                float est = fabsf((float)lastPx) / fabsf(dp);
                if (est > 1.0f && est < 500.0f)
                    g_pxPerDeg = g_pxPerDeg * 0.88f + est * 0.12f;
            }
        }

        float diff = target - cur;
        if (fabsf(diff) <= 0.15f) {
            haveLast = false;
            if ((conv++ % 120) == 0)
                Log("nade ON_TARGET pitch=%.2f target=%.2f", cur, target);
            Sleep(1);
            continue;
        }

        float px = diff * g_pxPerDeg;
        if (px > g_nadeMaxStep) px = g_nadeMaxStep;
        if (px < -g_nadeMaxStep) px = -g_nadeMaxStep;
        int ip = (int)(px >= 0 ? px + 0.5f : px - 0.5f);
        if (ip == 0) ip = (diff > 0) ? 1 : -1;

        InjectMouseDy(ip);
        lastPitch = cur;
        lastPx = ip;
        haveLast = true;
        if ((conv++ % 60) == 0)
            Log("nade MOVING pitch=%.2f target=%.2f diff=%.2f px=%d ppd=%.1f",
                cur, target, diff, ip, g_pxPerDeg);
        Sleep(1);
    }
    timeEndPeriod(1);
    Log("nade thread exit");
    return 0;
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

    // 分层窗口属性只在这里设置一次，不每帧重复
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

// 只在游戏窗口位置/尺寸真的变化时才调 SetWindowPos。
// 每帧调用会强制 DWM 反复重整合屏，是隐形掉帧主因。
static void SyncWindow()
{
    static int  lastX = -99999, lastY = -99999, lastW = -1, lastH = -1;
    static DWORD lastChk = 0;
    static HWND  lastGame = nullptr;

    DWORD now = GetTickCount();
    if (now - lastChk < 500) return;      // 每 500ms 检查一次就够
    lastChk = now;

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

    if (tl.x == lastX && tl.y == lastY && w == lastW && h == lastH && g_game == lastGame) return;

    BOOLEAN sizeChanged = (w != lastW || h != lastH);
    lastX = tl.x; lastY = tl.y; lastW = w; lastH = h; lastGame = g_game;
    g_w = w; g_h = h;
    SetWindowPos(g_win, HWND_TOPMOST, tl.x, tl.y, w, h, SWP_NOACTIVATE);

    /* 关键：D3D 缓冲必须和窗口客户区同尺寸，
     * 否则 D3D 会把缓冲缩放/裁切到窗口，屏幕坐标就多了一层未知变换，
     * 表现就是方框整体偏移。 */
    if (sizeChanged && g_sc && w > 0 && h > 0) {
        if (g_rtv) { g_rtv->Release(); g_rtv = nullptr; }
        g_ctx->ClearState();
        g_ctx->Flush();
        HRESULT hr = g_sc->ResizeBuffers(0, (UINT)w, (UINT)h, DXGI_FORMAT_UNKNOWN, 0);
        if (SUCCEEDED(hr)) {
            ID3D11Texture2D* bb = nullptr;
            g_sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&bb);
            if (bb) { g_dev->CreateRenderTargetView(bb, nullptr, &g_rtv); bb->Release(); }
            Log("swapchain resized to %dx%d", w, h);
        } else {
            Log("ResizeBuffers 0x%X", hr);
        }
    }
    Log("window synced %d,%d %dx%d", tl.x, tl.y, w, h);
}

static void SetClickThrough(bool on)
{
    LONG_PTR st = GetWindowLongPtrA(g_win, GWL_EXSTYLE);
    if (on) SetWindowLongPtrA(g_win, GWL_EXSTYLE, st | WS_EX_TRANSPARENT);
    else     SetWindowLongPtrA(g_win, GWL_EXSTYLE, st & ~WS_EX_TRANSPARENT);
}

// ================= 渲染线程：只画，不读内存 =================

// ================= YOLO screen-space detections =================
// Layout must match esp_detector.py.
#define YOLO_SHM_NAME L"Global\\yolo_esp_v1"
#define YOLO_MAGIC    0x444C4F59UL
#define YOLO_MAXDET   64

struct YOLO_DET {
    float x0, y0, x1, y1;   // screen pixels inside the captured region
    int   cls;              // 0 = diren (enemy), 1 = duiyou (teammate)
    float conf;
    int   pad[2];
};
struct YOLO_HDR {
    volatile LONG  Seq;
    unsigned long  Magic;
    unsigned long  Count;
    unsigned long  W, H;
    float          InferMs;
    unsigned long  Pad[2];
    YOLO_DET       Det[YOLO_MAXDET];
};

static HANDLE    g_yoloMap = nullptr;
static YOLO_HDR* g_yolo = nullptr;
static bool      g_yoloMode = false;

static bool YoloOpen()
{
    if (g_yolo) return true;
    g_yoloMap = OpenFileMappingW(FILE_MAP_READ, FALSE, YOLO_SHM_NAME);
    if (!g_yoloMap) return false;
    g_yolo = (YOLO_HDR*)MapViewOfFile(g_yoloMap, FILE_MAP_READ, 0, 0, sizeof(YOLO_HDR));
    if (!g_yolo) { CloseHandle(g_yoloMap); g_yoloMap = nullptr; return false; }
    Log("yolo shm ok magic=0x%X", g_yolo->Magic);
    return true;
}

static bool YoloRead(YOLO_HDR* out)
{
    if (!g_yolo) return false;
    for (int t = 0; t < 4; t++) {
        LONG a = g_yolo->Seq;
        if (a & 1) { YieldProcessor(); continue; }
        memcpy(out, (const void*)g_yolo, sizeof(YOLO_HDR));
        if (g_yolo->Seq == a) return true;
    }
    return false;
}

// Draw YOLO boxes. These are already screen pixels, so no projection at all.
static void DrawYolo(ImDrawList* dl)
{
    static YOLO_HDR y;
    if (!YoloRead(&y)) return;
    if (y.Magic != YOLO_MAGIC) return;

    unsigned n = y.Count;
    if (n > YOLO_MAXDET) n = YOLO_MAXDET;

    // scale from capture resolution to the overlay client size
    float sx = (y.W > 0) ? (float)g_w / (float)y.W : 1.0f;
    float sy = (y.H > 0) ? (float)g_h / (float)y.H : 1.0f;

    for (unsigned i = 0; i < n; i++) {
        const YOLO_DET& d = y.Det[i];
        float x0 = d.x0 * sx, y0 = d.y0 * sy;
        float x1 = d.x1 * sx, y1 = d.y1 * sy;
        if (x1 - x0 < 2.0f || y1 - y0 < 2.0f) continue;

        ImU32 col = (d.cls == 0) ? COL_ENEMY : COL_TEAM;
        dl->AddRect(ImVec2(x0, y0), ImVec2(x1, y1), col, 0.f, 0, g_thick);

        if (g_enemyBox || g_teamBox) {
            char t[48];
            const char* nm = (d.cls == 0) ? "enemy" : "ally";
            sprintf_s(t, "%s %.2f", nm, d.conf);
            dl->AddText(ImVec2(x0, y0 - 15.0f), col, t);
        }
        if (g_headDot) {
            float cx = (x0 + x1) * 0.5f;
            float r = (y1 - y0) * 0.06f + 6.0f;
            dl->AddCircle(ImVec2(cx, y0 + (y1 - y0) * 0.08f), r, col, 16, 1.2f);
        }
    }

    if (g_debug) {
        char st[160];
        sprintf_s(st, "YOLO n=%u  %.1f ms  %lux%lu -> %dx%d",
                  n, y.InferMs, y.W, y.H, g_w, g_h);
        dl->AddText(ImVec2(8, 44), COL_DEBUG, st);
    }
}

static void DrawFrame()
{
    float clear[4] = { 0.f, 0.f, 0.f, 0.f };
    g_ctx->OMSetRenderTargets(1, &g_rtv, nullptr);
    g_ctx->ClearRenderTargetView(g_rtv, clear);

    ImGui_ImplDX11_NewFrame();
    ImGui_ImplWin32_NewFrame();
    ImGui::NewFrame();

    ImDrawList* dly = ImGui::GetBackgroundDrawList();

    if (g_yoloMode) {
        // YOLO mode: detections are already screen pixels, nothing to project.
        if (!g_yolo) YoloOpen();
        DrawYolo(dly);
        if (g_debug) {
            char sy[160];
            sprintf_s(sy, "YOLO mode  buf=%dx%d  fps=%.0f", g_w, g_h,
                      ImGui::GetIO().Framerate);
            dly->AddText(ImVec2(8, 8), COL_DEBUG, sy);
        }
        ImGui::Render();
        ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
        DwmFlush();          /* 与桌面合成器同节拍，消除分层窗口的合成抖动 */
        g_sc->Present(0, 0);
        return;
    }

    static DrawCmd local[SHM_MAXENT];
    int n = 0;
    AcquireSRWLockShared(&g_cmdLock);
    n = g_cmdCount;
    if (n > SHM_MAXENT) n = SHM_MAXENT;
    if (n > 0) memcpy(local, g_cmd, sizeof(DrawCmd) * n);
    ReleaseSRWLockShared(&g_cmdLock);

    ImDrawList* dl = ImGui::GetBackgroundDrawList();

    /* 只在游戏位于前台时绘制：这是顶层窗口，否则会把方框画到浏览器/桌面上 */
    bool fg = (g_game && GetForegroundWindow() == g_game);

    /* 游戏不在前台或功能关闭时，立刻撤销手雷目标：
     * 闭环线程会持续抬角，不能让它留着过期目标。 */
    if (!fg || !g_nadePreview) InterlockedExchange(&g_nadeTargetValid, 0);

    if (n > 0 && fg) {
        // 1) 连线（最底层）
        if (g_snap) {
            int c = 0;
            for (int i = 0; i < n && c < g_snapMax; i++) {
                const DrawCmd& d = local[i];
                if (!d.enemy) continue;
                int alpha = (int)(160.0f * (1.0f - d.distM / g_maxEnt));
                if (alpha < 30) alpha = 30;
                dl->AddLine(ImVec2(g_w / 2.0f, (float)g_h), ImVec2(d.cx, d.y1),
                            IM_COL32(255, 59, 59, alpha), 0.8f);
                c++;
            }
        }
        // 2) 方框 + 血条 + 头标
        for (int i = 0; i < n; i++) {
            const DrawCmd& d = local[i];
            float x0 = d.x0, y0 = d.y0, x1 = d.x1, y1 = d.y1;

            if (d.enemy) {
                if (!g_enemyBox) continue;
                dl->AddRect(ImVec2(x0, y0), ImVec2(x1, y1), COL_ENEMY, 0.f, 0, g_thick);
                if (d.hasSkel && g_bones)
                    DrawRealSkeleton(dl, d, COL_BONE, 1.6f);
                else if (g_bonesFallback)
                    /* 这具身体此刻没有活体骨骼缓冲（堆里确实只存在 2 份）：
                     * 用按方框比例生成的骨架兜底，颜色调暗以便区分 */
                    DrawSkeleton(dl, x0, y0, x1, y1, COL_BONE_DIM, 3);
                else if (g_skeleton > 0)
                    DrawSkeleton(dl, x0, y0, x1, y1, COL_ENEMY, g_skeleton);
            } else {
                if (!g_loot) continue;
                ImU32 col = (d.kind == 1) ? COL_LOOT : COL_SUPPLY;
                if (strstr(d.name, "death_box")) col = COL_TRAP;
                dl->AddRect(ImVec2(x0, y0), ImVec2(x1, y1), col, 0.f, 0, 1.0f);
            }

            if (d.enemy && d.hp > 0) {
                float frac = d.hp > 100 ? 1.0f : d.hp / 100.0f;
                float barH = y1 - y0;
                dl->AddRectFilled(ImVec2(x0 - 5.0f, y1 - barH * frac), ImVec2(x0 - 2.0f, y1), HpColor(frac));
            }
            /* 护甲条：与血条同构的竖向条，贴在方框右侧（满值向上填充） */
            if (d.enemy && d.shieldMax > 0) {
                float sfrac = (float)d.shield / (float)d.shieldMax;
                if (sfrac < 0.0f) sfrac = 0.0f;
                if (sfrac > 1.0f) sfrac = 1.0f;
                float bh2 = y1 - y0;
                float bx0 = x1 + 4.0f, bx1 = x1 + 7.0f;
                /* 底槽：让空甲也能看出还有多少上限 */
                dl->AddRectFilled(ImVec2(bx0, y0), ImVec2(bx1, y1),
                                  IM_COL32(30, 40, 55, 160));
                if (sfrac > 0.0f) {
                    ImU32 sc = IM_COL32(90, 190, 255, 235);
                    if (sfrac <= 0.34f) sc = IM_COL32(80, 150, 220, 235);
                    dl->AddRectFilled(ImVec2(bx0, y1 - bh2 * sfrac),
                                      ImVec2(bx1, y1), sc);
                }
            }
            if (g_headDot && d.enemy && d.distM < 150.0f) {
                float r = 10.0f + 6.0f * (1.0f - d.distM / 150.0f);
                dl->AddCircle(ImVec2(d.cx, d.cyHead), r, COL_ENEMY, 16, 1.2f);
            }
        }
        // 3) 文字（按距离分级）
        for (int i = 0; i < n; i++) {
            const DrawCmd& d = local[i];
            float x0 = d.x0;
            float y0 = d.y0;
            if (d.enemy) {
                char t[64];
                if (d.distM <= 50.0f)      sprintf_s(t, "%s %dm", d.name[0] ? d.name : "", (int)d.distM);
                else if (d.distM <= 300.0f) sprintf_s(t, "%dm", (int)d.distM);
                else continue;
                dl->AddText(ImVec2(x0, y0 - 16.0f), COL_TEXT, t);
            } else {
                char t[48];
                sprintf_s(t, "%s %dm", d.name[0] ? d.name : "?", (int)d.distM);
                dl->AddText(ImVec2(x0, y0 - 14.0f), COL_TEXT, t);
            }
        }

        /* 高抛雷预览：光标停在哪具敌方方框内，就给哪具画弹道。
         * 只画不算：不按键、不改视角。 */
        if (g_nadePreview && fg) {
            /* 目标锁定：按下 Shift+左键 的瞬间，取准星下的实体并锁住，
             * 之后无论方框是否还压在准星上，都继续按这具身体解算，
             * 直到松键。nade-agent 就是这个行为；此前每帧按准星重选，
             * 视角一抬目标就丢，表现就是「只能抬到一定范围」。 */
            bool shift = (GetAsyncKeyState(VK_SHIFT) & 0x8000) != 0;
            bool lmb   = (GetAsyncKeyState(VK_LBUTTON) & 0x8000) != 0;
            bool keys  = shift && lmb;
            if (!keys) {
                InterlockedExchange(&g_nadeLockValid, 0);
                InterlockedExchange(&g_nadeTargetValid, 0);
            } else {                long cvx = g_w / 2;
                long cvy = g_h / 2;

                /* 还没锁定就先选一个目标 */
                if (!g_nadeLockValid) {
                    /* 选目标：优先「准星压在敌方方框内」，否则退化为「方位角最近」。
                     * 后者用的是全量实体坐标（g_entPos），不依赖是否被绘制——
                     * 这就是原版「取自己和对方坐标来算」的做法，
                     * 靶场里那些没显示方框/没被绘制的假人也能锁到。 */
                    int best = -1;
                    {
                        float bestArea = 1e18f;
                        for (int i = 0; i < n; i++) {
                            const DrawCmd& d = local[i];
                            if (!d.enemy) continue;
                            if (cvx < d.x0 || cvx > d.x1) continue;
                            if (cvy < d.y0 || cvy > d.y1) continue;
                            float area = (d.x1 - d.x0) * (d.y1 - d.y0);
                            if (area < bestArea) { bestArea = area; best = i; }
                        }
                        if (best >= 0) {
                            g_nadeLockInst = local[best].inst;
                            InterlockedExchange(&g_nadeLockValid, 1);
                            Log("nade LOCK(box) inst=0x%llX", g_nadeLockInst);
                        } else {
                            /* 方位角 + 俯仰角最近的全量实体 */
                            float bestD = 1e9f;
                            unsigned long long pick = 0;
                            AcquireSRWLockShared(&g_entPosLock);
                            int en = g_entPosN;
                            for (int i = 0; i < en; i++) {
                                float dx = g_entPos[i].x - g_lastCam[0];
                                float dy = g_entPos[i].y - g_lastCam[1];
                                float dz = g_entPos[i].z - g_lastCam[2];
                                float hd = sqrtf(dx * dx + dy * dy);
                                if (hd < 100.0f) continue;
                                float brg = atan2f(dy, dx) * 180.0f /
                                            3.14159265f;
                                float off = fmodf(brg -
                                                  g_lastAng[1] + 540.0f,
                                                  360.0f) - 180.0f;
                                if (fabsf(off) > 12.0f) continue;
                                float elev = atan2f(dz, hd) * 180.0f /
                                             3.14159265f;
                                if (fabsf(elev) > 35.0f) continue;
                                float d2 = fabsf(off) + fabsf(elev) * 0.3f;
                                if (d2 < bestD) {
                                    bestD = d2;
                                    pick = g_entPos[i].inst;
                                }
                            }
                            ReleaseSRWLockShared(&g_entPosLock);
                            if (pick) {
                                g_nadeLockInst = pick;
                                InterlockedExchange(&g_nadeLockValid, 1);
                                Log("nade LOCK(bearing) inst=0x%llX off=%.1f",
                                    pick, bestD);
                            } else {
                                /* 没锁上：把「最近的那个」打出来，看是被哪个
                                 * 门槛挡住（方位角 ±12 / 俯仰 ±35 / 距离） */
                                static DWORD lastMiss = 0;
                                DWORD mt = GetTickCount();
                                if (mt - lastMiss > 1000) {
                                    lastMiss = mt;
                                    float mnOff = 1e9f, mnElev = 0.0f;
                                    float mnDist = 0.0f;
                                    unsigned long long mnInst = 0;
                                    AcquireSRWLockShared(&g_entPosLock);
                                    for (int i = 0; i < g_entPosN; i++) {
                                        float dx2 = g_entPos[i].x - g_lastCam[0];
                                        float dy2 = g_entPos[i].y - g_lastCam[1];
                                        float dz2 = g_entPos[i].z - g_lastCam[2];
                                        float hd2 = sqrtf(dx2 * dx2 + dy2 * dy2);
                                        if (hd2 < 1.0f) continue;
                                        float brg2 = atan2f(dy2, dx2) *
                                                     57.29578f;
                                        float off2 = fmodf(brg2 -
                                                           g_lastAng[1] + 540.0f,
                                                           360.0f) - 180.0f;
                                        if (fabsf(off2) < fabsf(mnOff)) {
                                            mnOff = off2;
                                            mnElev = atan2f(dz2, hd2) * 57.29578f;
                                            mnDist = hd2 / 39.37f;
                                            mnInst = g_entPos[i].inst;
                                        }
                                    }
                                    ReleaseSRWLockShared(&g_entPosLock);
                                    Log("nade no-lock: nearest inst=0x%llX "
                                        "off=%.1f elev=%.1f dist=%.1fm",
                                        mnInst, mnOff, mnElev, mnDist);
                                }
                            }
                        }
                    }
                }

                /* 用锁定实体的当前坐标重算仰角（目标移出画面也照样能算） */
                if (g_nadeLockValid) {
                    float tx = 0.0f, ty = 0.0f, tz = 0.0f;
                    bool tgtFound = false;
                    AcquireSRWLockShared(&g_entPosLock);
                    int en = g_entPosN;
                    for (int i = 0; i < en; i++) {
                        if (g_entPos[i].inst == g_nadeLockInst) {
                            tx = g_entPos[i].x;
                            ty = g_entPos[i].y;
                            tz = g_entPos[i].z;
                            tgtFound = true;
                            break;
                        }
                    }
                    ReleaseSRWLockShared(&g_entPosLock);

                    if (!tgtFound) {
                        static DWORD lastLost = 0;
                        DWORD lt = GetTickCount();
                        if (lt - lastLost > 1000) {
                            lastLost = lt;
                            Log("nade lock lost: inst=0x%llX not in g_entPos "
                                "(n=%ld)", g_nadeLockInst, g_entPosN);
                        }
                        InterlockedExchange(&g_nadeLockValid, 0);
                        InterlockedExchange(&g_nadeTargetValid, 0);
                    } else {
                        float dx = tx - g_lastCam[0];
                        float dy = ty - g_lastCam[1];
                        float dz = tz - g_lastCam[2];
                        float D = sqrtf(dx * dx + dy * dy) - g_nadeOffset;
                        D += g_nadeAhead * 39.37f;   /* 前移：落点偏近时加大 */
                        if (D < 1.0f) D = 1.0f;
                        D *= g_nadeRangeScale;
                        float T = g_nadeFuse;
                        float A = D / T;
                        float B = (dz + 0.5f * g_nadeG * T * T) / T;
                        float reqV = sqrtf(A * A + B * B);
                        bool reach = (reqV <= g_nadeV0 * 1.06f);
                        float pitch = -(float)(atan2(B, A) * 180.0 /
                                               3.14159265358979);
                        float missM = (reqV - g_nadeV0) * T * 0.01905f;
                        {
                            static DWORD lastS = 0;
                            DWORD st = GetTickCount();
                            if (st - lastS > 1000) {
                                lastS = st;
                                Log("nade solve D=%.0fu(%.1fm) dz=%.0f "
                                    "reqV=%.0f reach=%d pitch=%.1f miss=%.2f",
                                    D, D / 39.37f, dz, reqV, (int)reach,
                                    pitch, missM);
                            }
                        }

                        g_nadeLockPitch = pitch;
                        InterlockedExchange(&g_nadeLockReach, reach ? 1 : 0);
                        if (reach) {
                            g_nadeTargetPitch = pitch;
                            InterlockedExchange(&g_nadeTargetValid, 1);
                        } else {
                            InterlockedExchange(&g_nadeTargetValid, 0);
                        }

                        char buf[112];
                        sprintf_s(buf, "%s %.1fdeg %.1fm reqV=%.0f miss=%+.1fm",
                                  reach ? "AIM" : "OUT", pitch,
                                  D / 39.37f, reqV, missM);
                        dl->AddText(ImVec2(30.0f, 150.0f),
                                    reach ? IM_COL32(120, 255, 140, 230)
                                          : IM_COL32(255, 110, 110, 220), buf);
                    }
                }
            }
        }
    } else if (g_debug) {
        const char* msg = g_shmBad ? "shm version mismatch - remap driver"
                        : (g_shm ? "waiting for entities" : "shm not found");
        dl->AddText(ImVec2(8, 8), IM_COL32(255, 180, 0, 220), msg);
    }

    if (g_debug) {
        // 中心十字 + 标尺：用来精确测量投影偏移
        ImU32 gc = IM_COL32(0, 200, 255, 140);
        float cx = g_w / 2.0f, cy = g_h / 2.0f;
        dl->AddLine(ImVec2(cx, cy - 40), ImVec2(cx, cy + 40), gc, 1.0f);
        dl->AddLine(ImVec2(cx - 40, cy), ImVec2(cx + 40, cy), gc, 1.0f);
        for (int x = 0; x < g_w; x += 100) {
            float t = (x % 500 == 0 && x > 0) ? 14.0f : 6.0f;
            dl->AddLine(ImVec2((float)x, 0), ImVec2((float)x, t), gc, 1.0f);
            if (x % 500 == 0 && x > 0) {
                char b[16]; sprintf_s(b, "%d", x);
                dl->AddText(ImVec2((float)x + 2, 16), gc, b);
            }
        }
        for (int y = 0; y < g_h; y += 100) {
            float t = (y % 500 == 0 && y > 0) ? 14.0f : 6.0f;
            dl->AddLine(ImVec2(0, (float)y), ImVec2(t, (float)y), gc, 1.0f);
            if (y % 500 == 0 && y > 0) {
                char b[16]; sprintf_s(b, "%d", y);
                dl->AddText(ImVec2(18, (float)y + 2), gc, b);
            }
        }
        // Debug crosses: mark where the projection says feet / head are.
        // If these land on the dummy's feet / head, the projection is correct.
        for (int i = 0; i < n; i++) {
            const DrawCmd& d = local[i];
            if (!d.enemy) continue;
            if (d.feetX >= 0) {
                ImU32 fc = IM_COL32(255, 0, 255, 255);
                dl->AddLine(ImVec2(d.feetX - 12, d.feetY), ImVec2(d.feetX + 12, d.feetY), fc, 2.0f);
                dl->AddLine(ImVec2(d.feetX, d.feetY - 12), ImVec2(d.feetX, d.feetY + 12), fc, 2.0f);
            }
            if (d.headX >= 0) {
                ImU32 hc2 = IM_COL32(0, 255, 255, 255);
                dl->AddLine(ImVec2(d.headX - 10, d.headY), ImVec2(d.headX + 10, d.headY), hc2, 2.0f);
                dl->AddLine(ImVec2(d.headX, d.headY - 10), ImVec2(d.headX, d.headY + 10), hc2, 2.0f);
            }
        }

        char st[256];
        sprintf_s(st, "draw=%d fps=%.0f buf=%dx%d | fov=%.0f entH=%.0f offX=%.0f offY=%.0f halfW=%.0f",
                  n, ImGui::GetIO().Framerate, g_w, g_h, g_fovH, g_entH, g_offX, g_offY, g_halfW);
        dl->AddText(ImVec2(8, 8), COL_DEBUG, st);
        dl->AddText(ImVec2(8, 26), COL_DEBUG, "UP/DN FOV  L/R offX  PgUp/Dn offY  Home/End entH  , . halfW  (backslash) dump");
    }

    if (g_showMenu) {
                ImGui::SetNextWindowSize(ImVec2(340, 400), ImGuiCond_FirstUseEver);
        ImGui::SetNextWindowSize(ImVec2(340, 520), ImGuiCond_FirstUseEver);
    ImGui::Begin("mdump ESP", &g_showMenu);
        ImGui::Checkbox("敌人", &g_enemyBox);
        ImGui::Checkbox("连线", &g_snap);
        ImGui::SliderInt("连线数", &g_snapMax, 1, 10);
        ImGui::Checkbox("头部标记", &g_headDot);
        ImGui::Checkbox("真实骨骼", &g_bones);
        ImGui::Checkbox("高抛雷预览(悬浮)", &g_nadePreview);
        ImGui::Checkbox("高抛雷自动抬角", &g_nadeAuto);
        ImGui::Checkbox("内置骨骼扫描", &g_boneScan);
        ImGui::Checkbox("权威坐标(arena)", &g_arenaOn);
        ImGui::TextDisabled("瞄准建议交给 nade-agent.cmd（原版流程），");
        ImGui::TextDisabled("两边同时开会互相抢驱动，表现为卡顿");
        ImGui::Text("手雷参数（按当前版本标定）");
        ImGui::SliderFloat("v0", &g_nadeV0, 900.0f, 1800.0f, "%.0f");
        ImGui::SliderFloat("引信", &g_nadeFuse, 2.5f, 5.0f, "%.2f s");
        ImGui::SliderFloat("重力", &g_nadeG, 600.0f, 900.0f, "%.0f");
        ImGui::SliderFloat("出手偏移", &g_nadeOffset, 0.0f, 120.0f, "%.0f u");
        ImGui::SliderFloat("射程系数", &g_nadeRangeScale, 0.60f, 1.20f, "%.3f");
        ImGui::SliderFloat("高度补偿", &g_nadeHeadUp, -100.0f, 150.0f,
                           "%.0f u");
        ImGui::SliderFloat("命中点前移", &g_nadeAhead, -3.0f, 5.0f, "%.2f m");
        ImGui::Text("热键: F8 v0-10  F9 v0+10  F10 g-10  F11 g+10");
        ImGui::Text("当前: v0=%.0f g=%.0f t=%.2f", g_nadeV0, g_nadeG,
                    g_nadeFuse);
        ImGui::Checkbox("物资", &g_loot);
        ImGui::Checkbox("调试信息", &g_debug);
        ImGui::SliderFloat("FOV(水平)", &g_fovH, 60.0f, 140.0f, "%.0f");
        ImGui::SliderFloat("玩家距离", &g_maxEnt, 50.0f, 500.0f, "%.0fm");
        ImGui::SliderFloat("物资距离", &g_maxLoot, 20.0f, 300.0f, "%.0fm");
        ImGui::SliderFloat("线宽", &g_thick, 0.5f, 4.0f, "%.1f");
        ImGui::SliderInt("帧率上限", &g_fpsCap, 30, 240);
        ImGui::Checkbox("提前量自适应", &g_leadAuto);
        ImGui::SliderFloat("提前量(秒)", &g_lead, 0.0f, 0.60f, "%.3f");
        ImGui::Separator();
        ImGui::Text("INSERT 菜单  F1 调试  END 退出");
        ImGui::End();
    }

    ImGui::Render();
    ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
    DwmFlush();          /* 与桌面合成器同节拍 */
    g_sc->Present(0, 0);
}

// ---------------- main ----------------
int main(int argc, char** argv)
{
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
    DeleteFileA("C:\\ProgramData\\ovl_dbg.txt");

    for (int i = 1; i < argc; i++) {
        if (!_stricmp(argv[i], "-fov") && i + 1 < argc) g_fovH = (float)atof(argv[++i]);
        else if (!_stricmp(argv[i], "-max") && i + 1 < argc) g_maxEnt = (float)atof(argv[++i]);
        else if (!_stricmp(argv[i], "-fps") && i + 1 < argc) g_fpsCap = atoi(argv[++i]);
        else if (!_stricmp(argv[i], "-debug")) g_debug = true;
        else if (!_stricmp(argv[i], "-yolo")) g_yoloMode = true;
    }

    if (!InitWindow()) return 1;
    if (!InitD3D()) return 1;

    IMGUI_CHECKVERSION();
    ImGui::CreateContext();
    ImGuiIO& io = ImGui::GetIO();
    io.IniFilename = nullptr;
    io.ConfigFlags |= ImGuiConfigFlags_NavEnableKeyboard;
    ImGui::StyleColorsDark();

    /* 中文字形：ImGui 自带字体只有 ASCII，菜单里写中文会显示成乱码。
     * 依顺序尝试系统里的 CJK 字体，优先微软雅黑，其次黑体/宋体。 */
    {
        const char* cjkFonts[] = {
            "C:\\Windows\\Fonts\\msyh.ttc",     /* 微软雅黑 */
            "C:\\Windows\\Fonts\\msyhl.ttc",
            "C:\\Windows\\Fonts\\simhei.ttf",   /* 黑体 */
            "C:\\Windows\\Fonts\\simsun.ttc",   /* 宋体 */
            "C:\\Windows\\Fonts\\Deng.ttf",     /* 等线 */
        };
        ImFontConfig cfg;
        cfg.OversampleH = 1;
        cfg.OversampleV = 1;
        cfg.FontNo = 0;
        for (const char* path : cjkFonts) {
            if (GetFileAttributesA(path) == INVALID_FILE_ATTRIBUTES) continue;
            ImFont* f = io.Fonts->AddFontFromFileTTF(
                path, 18.0f, &cfg, io.Fonts->GetGlyphRangesChineseFull());
            if (f) { Log("font loaded: %s", path); break; }
        }
        if (io.Fonts->Fonts.Size == 0) {
            io.Fonts->AddFontDefault();
            Log("font: fallback to default (no CJK font found)");
        }
    }
    if (!ImGui_ImplWin32_Init(g_win)) { Log("ImGui_ImplWin32_Init failed"); return 1; }
    if (!ImGui_ImplDX11_Init(g_dev, g_ctx)) { Log("ImGui_ImplDX11_Init failed"); return 1; }

    if (g_yoloMode) {
        if (!YoloOpen()) Log("yolo shm not found yet, will retry");
    } else {
        ShmOpen();
    }
    SyncWindow();

    // 数据线程：独立于渲染，锁 60Hz
    DeleteFileA(NADE_TARGET_FILE);   /* 旧版 naim 的输入文件，废弃 */
    HANDLE th = CreateThread(nullptr, 0, DataThread, nullptr, 0, nullptr);
    HANDLE thBone = CreateThread(nullptr, 0, BoneThread, nullptr, 0, nullptr);
    if (!thBone) Log("bone thread create failed");
    HANDLE thNade = CreateThread(nullptr, 0, NadeThread, nullptr, 0, nullptr);
    if (!th) Log("data thread create failed");
    if (!thNade) Log("nade thread create failed");

    Log("overlay running mode=%s fov=%.1f fps=%d", g_yoloMode ? "YOLO" : "MEMORY", g_fovH, g_fpsCap);

    bool prevIns = false, prevF1 = false;
    MSG msg;
    LARGE_INTEGER freq, prev;
    QueryPerformanceFrequency(&freq);
    QueryPerformanceCounter(&prev);

    while (g_running) {
        while (PeekMessageA(&msg, nullptr, 0, 0, PM_REMOVE)) {
            if (msg.message == WM_QUIT) { g_running = 0; break; }
            TranslateMessage(&msg);
            DispatchMessageA(&msg);
        }
        if (GetAsyncKeyState(VK_END) & 0x8000) break;

        bool ins = (GetAsyncKeyState(VK_INSERT) & 0x8000) != 0;
        if (ins && !prevIns) { g_showMenu = !g_showMenu; SetClickThrough(!g_showMenu); }
        prevIns = ins;

        bool f1 = (GetAsyncKeyState(VK_F1) & 0x8000) != 0;
        if (f1 && !prevF1) g_debug = !g_debug;
        prevF1 = f1;

        /* 手雷参数微调热键（与 11-25 SkyNade 版一致，对局中可直接按）：
         * F8 v0-10 / F9 v0+10 / F10 g-10 / F11 g+10 */
        {
            static bool p8 = false, p9 = false, p10 = false, p11 = false;
            bool k8  = (GetAsyncKeyState(VK_F8) & 0x8000) != 0;
            bool k9  = (GetAsyncKeyState(VK_F9) & 0x8000) != 0;
            bool k10 = (GetAsyncKeyState(VK_F10) & 0x8000) != 0;
            bool k11 = (GetAsyncKeyState(VK_F11) & 0x8000) != 0;
            if (k8 && !p8) {
                g_nadeV0 -= 10.0f;
                Log("nade v0=%.0f", g_nadeV0);
            }
            if (k9 && !p9) {
                g_nadeV0 += 10.0f;
                Log("nade v0=%.0f", g_nadeV0);
            }
            if (k10 && !p10) {
                g_nadeG -= 10.0f;
                Log("nade g=%.0f", g_nadeG);
            }
            if (k11 && !p11) {
                g_nadeG += 10.0f;
                Log("nade g=%.0f", g_nadeG);
            }
            p8 = k8; p9 = k9; p10 = k10; p11 = k11;

            /* F6 / F7：命中点前移 -0.2m / +0.2m（落点偏近就按 F7） */
            static bool p6 = false, p7 = false;
            bool k6 = (GetAsyncKeyState(VK_F6) & 0x8000) != 0;
            bool k7 = (GetAsyncKeyState(VK_F7) & 0x8000) != 0;
            if (k6 && !p6) {
                g_nadeAhead -= 0.2f;
                Log("nade ahead=%.2f m", g_nadeAhead);
            }
            if (k7 && !p7) {
                g_nadeAhead += 0.2f;
                Log("nade ahead=%.2f m", g_nadeAhead);
            }
            p6 = k6; p7 = k7;
        }

        // ---- 校准热键（全局生效，不需要 overlay 获得焦点）----
        {
            bool shift = (GetAsyncKeyState(VK_SHIFT) & 0x8000) != 0;
            float st5 = shift ? 5.0f : 1.0f;
            struct { int vk; float* val; float step; const char* name; } keys[] = {
                { VK_UP,    &g_fovH,  +1.0f * st5, "fov"  },
                { VK_DOWN,  &g_fovH,  -1.0f * st5, "fov"  },
                { VK_LEFT,  &g_offX,  -1.0f * st5, "offX" },
                { VK_RIGHT, &g_offX,  +1.0f * st5, "offX" },
                { VK_PRIOR, &g_offY,  -1.0f * st5, "offY" },   // PgUp
                { VK_NEXT,  &g_offY,  +1.0f * st5, "offY" },   // PgDn
                { VK_HOME,  &g_entH,  -2.0f * st5, "entH" },
                { VK_END,   &g_entH,  +2.0f * st5, "entH" },
                { VK_OEM_4, &g_boxWR, -0.01f * st5, "boxWR" }, // [
                { VK_OEM_6, &g_boxWR, +0.01f * st5, "boxWR" }, // ]
                { VK_OEM_COMMA, &g_halfW, -1.0f * st5, "halfW" },
                { VK_OEM_PERIOD,&g_halfW, +1.0f * st5, "halfW" },
            };
            static bool prevKey[12] = { false };
            for (int k = 0; k < 12; k++) {
                bool down = (GetAsyncKeyState(keys[k].vk) & 0x8000) != 0;
                if (down && !prevKey[k]) {
                    *keys[k].val += keys[k].step;
                    if (g_fovH  < 30.0f)  g_fovH  = 30.0f;
                    if (g_fovH  > 160.0f) g_fovH  = 160.0f;
                    if (g_entH  < 20.0f)  g_entH  = 20.0f;
                    if (g_entH  > 160.0f) g_entH  = 160.0f;
                    if (g_boxWR < 0.10f)  g_boxWR = 0.10f;
                    if (g_boxWR > 1.20f)  g_boxWR = 1.20f;
                    if (g_halfW < 2.0f)   g_halfW = 2.0f;
                    if (g_halfW > 60.0f)  g_halfW = 60.0f;
                    Log("TUNE %s=%.2f  |  fov=%.1f entH=%.1f offX=%.1f offY=%.1f boxWR=%.3f",
                        keys[k].name, *keys[k].val, g_fovH, g_entH, g_offX, g_offY, g_halfW);
                }
                prevKey[k] = down;
            }
            // F2: calibration point. Hover the cursor over a target's feet and
            // press F2. Records projected position, real cursor position, world
            // position and camera together, so the true FOV can be solved exactly
            // instead of eyeballing screenshots.
            static bool prevF2 = false;
            static bool prevF3 = false;
            bool f3 = (GetAsyncKeyState(VK_F3) & 0x8000) != 0;
            if (f3 && !prevF3) {
                g_skeleton = (g_skeleton + 1) % 4;
                Log("skeleton stage %d", g_skeleton);
            }
            prevF3 = f3;
            bool f2 = (GetAsyncKeyState(VK_F2) & 0x8000) != 0;
            if (f2 && !prevF2) {
                POINT mp; GetCursorPos(&mp);
                POINT cp = mp;
                if (g_game && IsWindow(g_game)) ScreenToClient(g_game, &cp);

                static DrawCmd snapCmd[SHM_MAXENT];
                int nc = 0;
                AcquireSRWLockShared(&g_cmdLock);
                nc = g_cmdCount; if (nc > SHM_MAXENT) nc = SHM_MAXENT;
                if (nc > 0) memcpy(snapCmd, g_cmd, sizeof(DrawCmd) * nc);
                ReleaseSRWLockShared(&g_cmdLock);

                // Aim method: the crosshair is the exact center of the game render,
                // so the target nearest to screen center is the one being aimed at.
                // Its projected box should be centered on that target; the delta
                // from screen center is exactly the offX/offY correction needed.
                float scx = g_w / 2.0f, scy = g_h / 2.0f;
                int best = -1; float bestD = 1e30f;
                for (int q = 0; q < nc; q++) {
                    float ccx = (snapCmd[q].x0 + snapCmd[q].x1) * 0.5f;
                    float ccy = (snapCmd[q].y0 + snapCmd[q].y1) * 0.5f;
                    float dd = (ccx - scx) * (ccx - scx) + (ccy - scy) * (ccy - scy);
                    if (dd < bestD) { bestD = dd; best = q; }
                }
                if (best >= 0) {
                    const DrawCmd& b = snapCmd[best];
                    float bcx = (b.x0 + b.x1) * 0.5f;
                    float bcy = (b.y0 + b.y1) * 0.5f;
                    Log("AIM cam=(%.2f,%.2f,%.2f) ang=(%.2f,%.2f) world=(%.3f,%.3f,%.3f) projC=(%.1f,%.1f) dX=%.1f dY=%.1f dist=%.2f fov=%.2f buf=%dx%d",
                        g_lastCam[0], g_lastCam[1], g_lastCam[2], g_lastAng[0], g_lastAng[1],
                        b.wX, b.wY, b.wZ, bcx, bcy,
                        bcx - scx, bcy - scy, b.distM, g_fovH, g_w, g_h);
                } else {
                    Log("AIM no target (targets=%d)", nc);
                }
            }
            prevF2 = f2;

            // 反斜杠：把当前参数整体打一遍，方便记录
            static bool prevBs = false;
            bool bs = (GetAsyncKeyState(VK_OEM_5) & 0x8000) != 0;
            if (bs && !prevBs) {
                Log("PARAMS fov=%.1f entH=%.1f offX=%.1f offY=%.1f boxWR=%.3f buf=%dx%d",
                    g_fovH, g_entH, g_offX, g_offY, g_boxWR, g_w, g_h);
            }
            prevBs = bs;
        }

        SyncWindow();
        DrawFrame();

        /* 实际渲染帧率（边框跟随速度的上限） */
        {
            static LARGE_INTEGER lastQ = { 0 };
            static int frames = 0;
            LARGE_INTEGER q, f2;
            QueryPerformanceFrequency(&f2);
            QueryPerformanceCounter(&q);
            frames++;
            if (lastQ.QuadPart == 0) lastQ = q;
            double dtSec = (double)(q.QuadPart - lastQ.QuadPart) /
                           (double)f2.QuadPart;
            if (dtSec >= 3.0) {
                Log("render fps=%.1f", frames / dtSec);
                lastQ = q;
                frames = 0;
            }
        }

        // 渲染锁帧：把本帧剩余时间睡掉，避免全速 while 抢 CPU
        if (g_fpsCap > 0) {
            LARGE_INTEGER now;
            QueryPerformanceCounter(&now);
            double elapsed = (double)(now.QuadPart - prev.QuadPart) / (double)freq.QuadPart;
            double target = 1.0 / (double)g_fpsCap;
            if (elapsed < target) {
                Sleep((DWORD)((target - elapsed) * 1000.0));
            }
            QueryPerformanceCounter(&prev);
        }
    }

    g_running = 0;
    if (th) { WaitForSingleObject(th, 1000); CloseHandle(th); }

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
