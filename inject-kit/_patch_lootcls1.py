import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) LootId 增加模型分类字段
s = s.replace(
    "struct LootId { unsigned long long inst; int id; DWORD tMs; int valid; };",
    """/* 模型分类（cls）：0=未知 1=死亡箱(loot_bin) 2=制造台 3=其它 prop */
struct LootId {
    unsigned long long inst;
    int   id;
    int   cls;
    DWORD tMs;
    int   valid;
};""")

# 2) 模型指针 -> 分类 的缓存 + 分类函数
anchor = "static int             g_lootNext = 0;"
assert s.count(anchor) == 1
s = s.replace(anchor, anchor + """

/* 模型路径（*(ent+0x30)）-> 分类。路径字符串是共享常量，
 * 按指针缓存，每个新指针只同步读一次。
 * 实测：loot_bin = 死亡箱/武器箱（稳定存在于 cl_entitylist），
 *       crafting_replicator = 制造台，其余多为场景道具/生物。 */
#define MODEL_CACHE_MAX 128
struct ModelCls { unsigned long long ptr; int cls; };
static ModelCls g_modelCls[MODEL_CACHE_MAX];
static int      g_modelClsN = 0;

static int ClassifyModelPath(const char* p)
{
    if (!p || !p[0]) return 0;
    if (strstr(p, "loot_bin"))           return 1;   /* 死亡箱 */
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
}""")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("model class scaffolding added")
