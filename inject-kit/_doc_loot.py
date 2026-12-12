import io

base = r"E:\Users\MYX\Desktop\test-game"
doc = base + r"\上下文衔接.md"

add = """

---

## 十七、物资/物品扫描（2026-12-12）

### 17.1 已确认的字段

| 字段 | 偏移 | 说明 |
|---|---|---|
| signifier 类名 | `*(ent+0x478)` → 字符串 | `prop_survival` / `prop_dynamic` / `prop_script` / `player` |
| 模型路径 | `*(ent+0x30)` → 字符串 | 如 `mdl/props/loot_bin/loot_bin_01_loba.rmdl` |
| 物品 ID | `ent+0x15D4`（m_customScriptInt） | 只在 `prop_survival` 上有值（实测 270），其余为 0 |
| 武器名索引 | `ent+0x15E0` | 实测恒为 0，本版不可用 |

模型路径是**通用**的：所有 prop 都有，能直接分类。

### 17.2 三者的区别（实测）

```
mdl/props/loot_bin/loot_bin_01_loba.rmdl   地图固定摆放的「SUPPLIES」物资箱（在表里）
mdl/props/crafting_replicator/...          制造台（在表里）
mdl/door/...、mdl/Creatures/...             门、飞龙、鸟等场景/生物（在表里）
```

而 **玩家死亡掉落的箱子** 和 **地面散落道具**（弹药、注射器、护甲）**都不在 cl_entitylist**
—— 实测站在死亡箱 2m 处，表里最近的实体在 96.8m 外。

### 17.3 已落地的功能

- `kind=1` 实体按模型路径分类，只画「物资箱」(cls=1) 与「死亡箱」(cls=5)，
  门/跳板/制造台/生物全部过滤（之前框全标在跳板上）
- 模型路径按指针缓存，每个新指针只同步读一次
- 物资箱标注「物资箱」；死亡箱模型名含 deathbox 时标注「死亡箱」
- 物品 ID 走外部表 `C:\\ProgramData\\loot_names.txt`（每 10 秒重读）

### 17.4 未解决：WorldItem / 死亡箱链表

开源资料（UC 主流方案）把地面物资分两条路线：

```
路线1  cl_entitylist + prop_survival + m_customScriptInt
       简单，但只能抓到一部分；本版实测一个都抓不到
路线2  独立的 WorldItem / WorldObject 链表
       能抓全部地面道具，但偏移随版本变，通常靠堆扫描定位
```

**下一步计划（B 路线的具体做法）**：

1. 在一局里站在死亡箱旁边（2m 内），记录相机的世界坐标
2. 在模块 .rdata 里找死亡箱模型名字符串（先确认死亡箱用的 rmdl 名）
3. 扫描游戏堆，找**指向该字符串的指针**——那些就是死亡箱实体的模型指针
4. 从这些对象回溯：谁持有它（数组基址 / 链表 next 指针）→ 得到物品链表
5. 得到链表后，逐节点读 模型指针 + 坐标 + 物品 ID

关键判据：对象里必须有一个 float 三元组等于「相机坐标 + 前方 2m」附近的位置，
用它排除误命中。

### 17.5 注意

- 死亡箱内的物品（箱子里面的弹药/枪）**不在任何世界链表里**，
  那是容器内部数据，需要额外读容器结构，属独立课题
- 地面物品有生命周期，被捡走后要从链表消失，必须做有效性判断
- 数量大，必须做距离裁剪（当前 `g_maxLoot = 120m`，菜单可调）
"""

with io.open(doc, "a", encoding="utf-8") as f:
    f.write(add)
print("doc updated")
