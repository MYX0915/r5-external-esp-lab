import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 用外部文件表代替写死的 switch：C:\ProgramData\loot_names.txt
#    格式：  id  名称  可选十六进制颜色
old = """/* 物品 id -> 显示名。id 来自实体 +0x15D4（SurvivalLootId）。
 * 目前只有少量 id 有据可查，其余先显示「物资#id」，
 * 在靶场/对局里逐个核对后再补全。 */
static const char* LootName(int id)
{
    switch (id) {
    case 98: case 99: case 100: case 101: case 102: case 103:
        return "R-301";
    case 137: case 141: case 226:
        return "P2020";
    case 187: return "弹药";
    case 242: return "护盾电池";
    case 254: return "护甲(Lv3)";
    case 270: return "物资#270";
    default:  return nullptr;
    }
}"""

new = """/* 物品 id -> 显示名（外部表，方便随时补全，不用重新编译）
 * 文件：C:\\ProgramData\\loot_names.txt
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
    if (fopen_s(&f, "C:\\\\ProgramData\\\\loot_names.txt", "r") == 0 && f) {
        char line[128];
        while (n < LOOT_TABLE_MAX && fgets(line, sizeof(line), f)) {
            if (line[0] == '#' || line[0] == '\\n' || line[0] == '\\r') continue;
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
    Log("loot table: %d entries", n);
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
}"""

assert s.count(old) == 1
s = s.replace(old, new)

# 2) 启动时载入 + 定时重载（放在 DataThread 的日志节流处，简单可靠）
old2 = """        if (t0 - lastLog > 1000) {
            lastLog = t0;"""
new2 = """        if (t0 - lastLog > 1000) {
            lastLog = t0;
            {
                static DWORD lastTab = 0;
                DWORD nowT = GetTickCount();
                if (nowT - lastTab > 10000) { lastTab = nowT; LootTableLoad(); }
            }"""
assert s.count(old2) == 1
s = s.replace(old2, new2)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("external loot table wired")
