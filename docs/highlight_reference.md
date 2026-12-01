# Apex DX12 高亮系统：关键原文摘录与实测对照

> 来源：UnknownCheats `[Information] [DX12] Apex Legends Highlight System`
> （作者 Zedvy，回复者 TingCPP）+ UC 训练场 Dummy 专题帖
> 用途：本项目的结构判据参考。**外部资料只能提出假设，不能代替本版本实测。**
>
> 最后更新：2026-11-30
> 本次更新：把已被实测推翻的结论明确标注，避免误导后续工作

---

## ① 实体 HighlightSettings 与全局表的关系

### 原文摘抄

> The DX12 build resolves highlight styles through a global HighlightSettings table.
> The table is a continuous array of style records stored on heap. The global module
> RVA only holds a pointer to this heap array, not the table data itself.
>
> Entity contains DT_HighlightSettings struct. `genericContexts[0]` stores **row index
> (style number)** rather than pointer.
> When focused mask bit is set, renderer takes this index and dereferences the global
> heap table to fetch color, param1, drawFunc, visibility flags and other render
> parameters for that row.
>
> `genericContexts[0]` and selector are not guaranteed equal when idle. Activation
> procedure aligns them to same row index to make slot0 resolve correctly.
> `focused` is not simple boolean toggle; it is a bitmask for context slots. Toggling
> `fadeParity` triggers the engine to refresh highlight state for this entity.

### 中文精简

```
DX12 版本的高亮样式由【全局堆上的 HighlightSettings 表】解析。
游戏模块静态段仅存放指向该堆数组的指针，不包含表本身数据。

实体内部自带 DT_HighlightSettings 结构体，
genericContexts[0] 存储【行索引（样式编号）】，不是内存指针。

当 focused 掩码置位，渲染器拿这个索引去全局堆表读取该行的
颜色、绘制参数、可见性标记等渲染参数。

闲置状态下 genericContexts[0] 与 selector 不一定相等；
激活时需要把两者对齐到同一个行索引，保证 slot0 正常解析。

focused 是上下文槽的位掩码，不是布尔开关；
翻转 fadeParity 才会触发引擎刷新该实体的高亮状态。
```

### 本项目实测对照

| 资料观点 | 实测结果 | 状态 |
|---|---|---|
| 表在堆上，模块里只有指针 | `scan32` 在堆里找到表，模块 RVA 读出的是无效值 | ✅ 吻合 |
| `genericContexts` 存行索引 | 写 `contexts[1]` 确实改变描边 | ✅ 吻合 |
| `focused` 是槽位位掩码 | `focused = 3`（bit0\|bit1）生效 | ✅ 吻合 |
| 翻转 `fadeParity` 才刷新 | 不翻转时部分实体不生效 | ✅ 吻合 |
| **`contexts[0]` 是模型描边用的槽** | **实际是 `contexts[1]`（+0x2A1）** | ❌ **资料有误** |
| **改 `teamIndex`/`Bits` = 0 就能解除队伍过滤** | **完全无效；必须改 `m_iTeamNum`** | ❌ **资料有误** |

### ⚠️ 早期错误结论（已推翻）

本文件早期版本曾写过：

```
"路线 A 完全成立：只写实体侧字段，指向游戏预置行（row 50），
 不需要读取或修改全局堆表。
 teamIndex/Bits = 0（解除队伍过滤）"
```

**这是错的。**实测结论：

```
✗ 只改 teamIndex(+0x1D4) / teamBits(+0x1E4) → 完全无效果
  它们只是高亮内部的过滤掩码，不能切换渲染分支

✓ 必须改 m_iTeamNum(+0x340) = 我方队伍号
  引擎只对「同队实体」进入高亮采集，非队友实体根本不采集
```

---

## ② 训练场假人不进入渲染队列

### 原文摘抄

> Training Dummy (`CPracticeDummy` / `CTrainingDummy`) entities do not get added to
> the render highlight collection pipeline.
> Even if you fully write the DT_HighlightSettings fields on dummy entities, renderer
> skips them during highlight gather pass, glow will not draw.
>
> Dummy signifier/classname: `CPracticeDummy`, `CTrainingDummy`, npc_dummy.
> Team index often 97.
> For reliable glow validation you have to test inside real match, firing range
> cannot be used to verify player outline rendering.

### 中文精简

```
训练场假人（CPracticeDummy / CTrainingDummy）不会被送入高亮渲染收集管线。
即使完整写入假人实体的 DT_HighlightSettings 全部字段，
渲染器在高亮收集阶段直接跳过，不会绘制轮廓。

假人队伍号常为 97。
想要可靠验证玩家轮廓效果，必须进入正式对局。
```

### 本项目实测对照

**已用三组对照实验证伪「假人能出描边」**（主文档第 151 节）：

| 组 | 配置 | 结果 |
|---|---|---|
| A | `contexts[0]=28, focused=1` | 无描边 |
| B | `contexts[1]=28, focused=2` | 无描边 |
| C | `contexts[0]=8, focused=1` | 无描边 |

假人身上的红色穿墙剪影是 `CPracticeDummy` 类内置的渲染标记，
与 `DT_HighlightSettings` 无关，写入该结构体不会产生描边，
某些情况下还会覆盖掉原有红剪影。

```
训练场可以验证：实体枚举、ESP 框、距离、本地玩家识别、血量读取
训练场不能验证：Glow 轮廓渲染
```

---

## ③ 样式行结构（TingCPP 版本，比 Zedvy 准确）

```c
struct HighlightSettings_t {
    uint8_t insideFunction;    // +0x00 byte0
    uint8_t outsideFunction;   // +0x00 byte1
    uint8_t outlineRadius;     // +0x00 byte2
    uint8_t state:6, shouldDraw:1, postProcess:1;  // +0x00 byte3  ★
    Color color;               // +0x04  RGB
    Color color2;              // +0x10  第二组颜色
    float nearFadeDist;        // +0x1C
    float farFadeDist;         // +0x20
    uint32_t focusedInside;    // +0x24
    uint32_t focusedOutside;   // +0x28
    uint32_t Flags;            // +0x2C
    uint32_t DrawFunc;         // +0x30  = visibility
};
```

### ⚠️ 最关键的一条：postProcess 位（本项目实测发现，资料未提及）

```
byte3（+0x00 的最高字节）的 bit31 = postProcess

  0x40 → 只渲染 UI 标记（小队面板条目、头顶菱形），模型描边不出现
  0xC0 → 渲染模型描边

本版本 row 0~102 全扫描结果：
  只有 row 50（0xC040670F）的 byte3 == 0xC0
  row 28（0x40408C8B）是 0x40，但因为走「友方原生分支」例外，也能渲染
  row 82 / 70 / 63 全部 0x40，模型描边不出现
```

**这条资料里没有，是本项目实测得出的。**

### `+0x10` 字段的争议

| 说法 | 依据 |
|---|---|
| Zedvy：`parameter10~1C`，语义未确认 | 原帖 |
| TingCPP：`color2`，第二组颜色 | 回复 |
| 本项目实测：row 50 的 `+0x10` 读到 `(0.5, 600, 1000)` | 超出颜色范围，更像参数 |

结论：**不同行可能两种解读都成立**，改这一区时要谨慎。

---

## ④ visibility / DrawFunc 枚举

```c
enum eHIGHLIGHT_VIS {
    HIGHLIGHT_VIS_NONE = 0,
    HIGHLIGHT_VIS_FORCE_ON = 1,
    HIGHLIGHT_VIS_ALWAYS = 2,        // 穿墙
    HIGHLIGHT_VIS_OCCLUDED = 3,
    HIGHLIGHT_VIS_FULL_VIEW = 4,
    HIGHLIGHT_VIS_LOS = 5,
    HIGHLIGHT_VIS_LOS_ENTSONLYCONTENTSBLOCK = 6,
    HIGHLIGHT_VIS_LOS_ENTSONLY_BLOCKSCAN = 7,
};
```

### 本项目实测补充

```
本版本 row 50 的 DrawFunc 读到 8 —— 枚举范围外的值，但实测穿墙
本版本所有 visibility=2 的行：30 / 31 / 32 / 45 / 68 / 70 / 82
  全部 byte3 = 0x40，模型描边都渲染不出来
⇒ 「vis=2 就能穿墙描边」不成立，postProcess 位是前置条件
```

---

## ⑤ eHIGHLIGHT_FLAG（来自 TingCPP 回复）

```c
enum eHIGHLIGHT_FLAG {
    HIGHLIGHT_FLAG_NO_REQUIREMENTS = (0 << 0),
    HIGHLIGHT_FLAG_ADS_FADE = (1 << 1),
    HIGHLIGHT_FLAG_REQUIRE_CAN_PICK_UP_CLIP = (1 << 2),
    HIGHLIGHT_FLAG_REQUIRE_CAN_PICK_UP_OFFHAND = (1 << 3),
    HIGHLIGHT_FLAG_REQUIRE_PILOT = (1 << 4),
    HIGHLIGHT_FLAG_REQUIRE_TITAN = (1 << 5),
    HIGHLIGHT_FLAG_REQUIRE_SAME_TEAM = (1 << 6),
    HIGHLIGHT_FLAG_REQUIRE_DIFFERENT_TEAM = (1 << 7),
    HIGHLIGHT_FLAG_REQUIRE_FRIENDLY_TEAM = (1 << 8),
    HIGHLIGHT_FLAG_REQUIRE_ENEMY_TEAM = (1 << 9),
    HIGHLIGHT_FLAG_REQUIRE_LOCAL_PLAYER_IS_OWNER = (1 << 10),
    HIGHLIGHT_FLAG_REQUIRE_LOW_MOVEMENT = (1 << 11),
    HIGHLIGHT_FLAG_REQUIRE_HIGH_MOVEMENT = (1 << 12),
    HIGHLIGHT_FLAG_CHECK_OFTEN = (1 << 13),
    HIGHLIGHT_FLAG_DISABLE_DEATH_FADE = (1 << 14),
    HIGHLIGHT_FLAG_TEAM_AGNOSTIC = (1 << 15),      // ← 值得关注
    HIGHLIGHT_FLAG_ADDITIONAL_LOS_CHECKS = (1 << 16),
};
```

**`HIGHLIGHT_FLAG_TEAM_AGNOSTIC = (1 << 15)` 值得关注**：
如果能找到一条 flags 里带这一位的行，也许就不需要改 `m_iTeamNum`。
本项目实测过的行 flags 全部为 0，未验证过带该位的行。

---

## ⑥ 引用纪律

```
外部资料（L0）：只能提出可测试假设
本项目实测（L1/L2/L3/L4）：才是结论依据
L4（字段能影响行为）≠ L5（机制已证明）

本文件所有"原文摘抄"都属于 L0。
即使与本项目实测吻合，也只提升为"强相关性"，
不构成对当前 build 的字段语义证明。

反过来：资料与本项目实测冲突时，以实测为准。
本文件已标注两处资料错误（contexts[0] vs [1]、teamIndex 能否解除队伍过滤）。
```

---

## ⑦ 与当前实现的关系

```
资料给的是「结构长什么样」
本项目实测补上了「哪些行能渲染」「需要什么前置条件」

当前可用配置（2026-11-30）：
  m_iTeamNum(+0x340)              = 我方队伍号
  contexts[0]/[1](+0x2A0/+0x2A1)  = 50        ← 唯一有 postProcess 位的行
  focused(+0x2A8)                 = 3
  fadeDuration(+0x2AC)            = 1.0f
  parity(+0x2B4)                 ^= 1（行号变化时）

完整实现见 docs/GLOW-COMPLETE-GUIDE.md
```

---

# 敌人头顶血条（EnemyHealthBar RUI）调研结论

> 记录时间：2026-12-02 03:20
> 对齐 UC 论坛逆向共识 + 本项目实测

## 一、两套 HUD 必须分开看

| 类型 | 控制者 | 能否用 netvar 触发 |
|---|---|---|
| 名字 / 小队标签 HUD | `m_nameVisibilityFlags` (+0x868) | 部分（只控制文本标签） |
| EnemyHealthBar 命中血条 | RUI 脚本实例 | ❌ 不能 |
| ReconScan（希尔 Q）血条 | RUI 脚本实例 + `IsPlayer()` 校验 | ❌ 不能 |

**关键**：EnemyHealthBar 和 ReconScan 血条都是 **RUI 脚本实例**，
实例创建不在 netvar 控制范围内。

## 二、实体 netvar 测试记录（全部失败）

| 字段 | 偏移 | 所属类 | 结果 |
|---|---|---|---|
| `m_iHealth` | +0x330 | DT_BaseEntity | 改数值生效，但不触发血条 |
| `m_shieldHealth` | +0x18C | DT_BaseEntity | 同上 |
| `m_damageComboLatestUpdateTime` | +0x2964 | — | 同上 |
| `m_hudInfo_visibilityTestAlwaysPasses` | +0x1A6A | DT_BaseCombatCharacter | 置 1 后血条不出现 |

**结论**：实体侧 netvar 全部试完，无法新建任何 RUI 实例。

## 三、各字段的真实作用

### `m_hudInfo_visibilityTestAlwaysPasses` (+0x1A6A)

```
作用：绕过 HUD 的可见性遮挡校验
范围：只影响「已经创建好的 RUI 能否渲染」
限制：不负责新建 RUI 实例
价值：等成功创建 RUI 之后，用它实现穿墙显示
```

### `m_nameVisibilityFlags` (+0x868)

```
作用：实体名字、小队标签这类基础文本 HUD 的可见性
限制：与 EnemyHealthBar 无关
```

## 四、`reconScanRUIs` 为什么在偏移表里找不到

```
它是 Squirrel 脚本层数组，挂在本地玩家实体的脚本实例上
不属于 datamap / netvar 结构体
→ 任何偏移表都不会列出它
→ 读写 BaseCombatCharacter 的 netvar 无法触及它
```

这也是靶场 Dummy 无法用希尔 Q 血条的根因之一。

## 五、四条路线难度对照

| 路线 | 对象 | 难度 | 说明 |
|---|---|---|---|
| ① netvar 开关 | Netvar 布尔 | ⭐ | 只能控制已有 RUI 渲染，**不能创建 RUI** |
| ② 名字标志 | Netvar 标志 | ⭐ | 只控制文本标签，对血条无效 |
| ③ 访问 Squirrel script instance | Squirrel VM | ⭐⭐⭐⭐ | 需逆向 VM，遍历脚本对象数组找 `reconScanRUIs` |
| ④ 调用 `ReconScan_ShowHudForTarget` | 进程内调用 | ⭐⭐⭐⭐ | 需在游戏进程上下文执行；靶场 Dummy 有 `IsPlayer()` 拦截 |

## 六、当前唯一可行路线

```
RUI 实例指针快照差分
  ① 开枪触发血条
  ② 【血条显示】和【血条消失】各做一次内存快照
  ③ 差分定位 RUI 实例指针
  ④ 对候选做结构探测，找 vtable / isVisible / lifetime
```

工具：`inject-kit/rui-find.ps1`

### 已有障碍

```
· find32 扫描 46~97 秒，而血条只存活 3 秒
· findptrs 损坏（sections=0）
· xref 单次上限 64MB
· 全内存命中含大量空间网格噪音（0x482B8B08 起步长 0x20F80 的数组）
```

### 下一轮前置工作

```
① 修 findptrs 的 PE 节表解析
② find32 扫描跳过未提交区域，提速到 1 秒内
③ 或找到 RUI 实例的 lifetime 字段延长存活
```
