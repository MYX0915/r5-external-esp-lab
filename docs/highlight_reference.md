# Apex DX12 高亮系统：关键原文摘录

> 来源：UnknownCheats `[Information] [DX12] Apex Legends Highlight System`
> 与 UC 训练场 Dummy 专题帖
> 用途：本项目的结构判据参考。**注意：外部资料只能提出假设，不能代替本版本实测。**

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
颜色、param1、绘制函数、可见性标记等渲染参数。

闲置状态下 genericContexts[0] 与 selector 不一定相等；
激活时需要把两者对齐到同一个行索引，保证 slot0 正常解析。

focused 不是简单布尔开关，是上下文槽的位掩码；
翻转 fadeParity 才会触发引擎刷新该实体的高亮状态。
```

### 对本项目的结论

**路线 A 完全成立：只写实体侧字段，指向游戏预置行（row 50），
不需要读取或修改全局堆表。**

渲染器会自动去全局表拿该行的原生颜色与绘制参数。

```
含义：
  · 不需要拿到全局表的堆地址
  · 不需要 glowsearch 扫描
  · 只需要实体侧：genericContexts[0] = 50
                  focused         |= 1
                  fadeDuration    = 1.0
                  fadeParity      ^= 1
                  teamIndex/Bits  = 0（解除队伍过滤）
```

**同时也解释了 `glowsearch candidates=0` 的原因**：
之前扫的是模块镜像，而表根本不在模块里——模块里只有那个指针。

---

## ② 训练场假人不进入渲染队列

### 原文摘抄

> Training Dummy (`CPracticeDummy` / `CTrainingDummy`) entities do not get added to
> the render highlight collection pipeline.
> Even if you fully write the DT_HighlightSettings fields on dummy entities, renderer
> skips them during highlight gather pass, glow will not draw.
> Some users reported rare partial glow on certain dummy variants, but this is
> inconsistent and cannot be relied on for validation.
>
> Dummy signifier/classname: `CPracticeDummy`, `CTrainingDummy`, npc_dummy.
> Team index often 97.
> For reliable glow validation you have to test inside real match, firing range
> cannot be used to verify player outline rendering.

### 中文精简

```
训练场假人实体（CPracticeDummy / CTrainingDummy）不会被送入高亮渲染收集管线。
即使完整写入假人实体的 DT_HighlightSettings 全部字段，
渲染器在高亮收集阶段直接跳过，不会绘制轮廓。

有少数用户反馈特定假人变体偶尔出现轮廓，但现象不稳定，
不能作为验证实验的依据。

假人特征：类名 CPracticeDummy、CTrainingDummy，signifier 含 npc_dummy，
队伍号常为 97。

想要可靠验证玩家轮廓效果，必须进入正式对局测试；
训练场不能用来验证玩家描边渲染。
```

### 对本项目的结论

```
训练场可以验证：实体枚举、ESP 框、距离、本地玩家识别、血量读取
训练场不能验证：Glow 轮廓渲染（假人被渲染队列硬过滤）
```

**这意味着之前的训练场高亮验证计划本身有缺陷**，
主文档第 121~135 节里所有"在训练场跑高亮判据"的设想都要改成对局内执行。

---

## ③ 与本项目已验证事实的对照

| 资料观点 | 本项目实测 | 状态 |
|---|---|---|
| EntityList 是带序列号的槽数组，空槽为 0 | `cla` 枚举出 58 个 vtable、数百实体，首段大量空槽 | ✅ 吻合 |
| 全局 RVA 只存表指针，表在堆 | `glowsearch` 扫模块 223MB 得 0 候选 | ✅ 吻合 |
| `+0x10/+0x14/+0x18` 是 param1，不是 color2 | 行 50 的 inside/outside = 15/103 对应 void_vision_self | ✅ 吻合 |
| focused 是槽位掩码，不是布尔开关 | 尚未验证 | ⏳ 待测 |
| toggle fadeParity 才刷新状态 | 尚未验证 | ⏳ 待测 |
| 假人不进渲染队列 | 尚未验证（训练场本就无法验证） | ❌ 无法在训练场证伪 |

---

## ④ 引用纪律

```
外部资料（L0）：只能提出可测试假设
本项目实测（L1/L2/L3/L4）：才是结论依据

本节所有"原文摘抄"都属于 L0，
即使与本项目实测吻合，也只提升为"强相关性"，
不构成对当前 build 的字段语义证明。
```
