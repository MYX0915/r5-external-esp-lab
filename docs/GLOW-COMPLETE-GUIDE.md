# Apex Legends DX12 原生高亮（Glow）完整实现指南

> **本文是本项目对 Apex 引擎高亮系统逆向的最终成果记录。**
>
> 最后更新：2026-12-01
>
> **物资 / 武器 / 假人的行号映射与外观字段见 [`ROW-MAP.md`](ROW-MAP.md)** ——
> 那部分机制与玩家完全不同（引擎按类型自动绑定行号，无需队伍伪装）。
> 验证环境：`R5pc_r5-310_J40_CL11775409_FSv31_0_2026_11_18` / Windows / RTX 3060 / DX12

---

## 一、成果概述

### 1.1 已实现的能力

| 能力 | 状态 | 说明 |
|---|---|---|
| 全自动初始化 | ✅ | 启动驱动 + 启动游戏，无需任何手动操作 |
| 敌人橙色模型描边 | ✅ | 300 米内，穿墙可见 |
| 队友原生蓝色描边 | ✅ | 零干预，保持游戏原生 |
| 走出范围自动还原 | ✅ | 敌人离开 300 米后恢复真实队伍 |
| 全局高亮表零污染 | ✅ | 只用原生 row 50，不修改任何行内容 |

### 1.2 一句话原理

```
引擎只对「同队实体」渲染模型描边
  → 把敌人的 m_iTeamNum 改成我方队伍号
  → 实体进入「友方高亮管线」
  → contexts[1] 指向 row 50（唯一有 postProcess 位的原生行）
  → 模型上出现橙色描边，且穿墙
```

### 1.3 每局使用流程

```
① 双击 启动.cmd       （映射驱动，必须在游戏启动前）
② 启动 Apex → 排一局
③ 进对局后自动完成：
     findlocal → 读我方队伍 → 扫描高亮表（约 2 分钟）→ 自动开启
④ 之后全自动，换局/换队/换角色都自适应
```

---

## 二、完整机制

### 2.1 数据流

```
实体 (C_Player)
  ├─ +0x340  m_iTeamNum          ← gather 门槛：只有同队才进入高亮采集
  └─ +0x2A0  DT_HighlightSettings
       ├─ contexts[0]  0x2A0      上下文槽 0
       ├─ contexts[1]  0x2A1      上下文槽 1  ★ 模型描边用这个
       ├─ contexts[2]  0x2A2
       ├─ contexts[3]  0x2A3
       ├─ focused      0x2A8      位掩码：bit0→槽0，bit1→槽1
       ├─ fadeDuration 0x2AC      float，为 0 则引擎丢弃
       ├─ parity       0x2B4      必须翻转才触发刷新
       ├─ teamIndex    0x1D4      高亮内部过滤器（不能切换渲染分支）
       └─ teamBits     0x1E4
                    ↓
        全局高亮表（堆上连续数组，stride 0x34，实测 0~102 行有效）
          row = contexts[N]
          row + 0x00  functionBits（byte3 的 bit31 = postProcess）
          row + 0x04  color RGB
          row + 0x10  color2（TingCPP 定义）
          row + 0x30  visibility / DrawFunc
                    ↓
              后处理描边渲染
```

### 2.2 让敌人出现描边的五个必要条件

**缺一不可：**

```
① m_iTeamNum(+0x340) = 我方队伍号
   否则引擎按「敌方」处理，不进入高亮采集，什么都不渲染

② contexts[0]/[1](+0x2A0/+0x2A1) = 50
   必须指向「有 postProcess 位」的原生行（本版本只有 row 50）

③ focused(+0x2A8) = 3

④ fadeDuration(+0x2AC) = 1.0f

⑤ parity(+0x2B4) ^= 1（行号变化时才翻转）
   不翻转引擎不会重新读取配置
```

### 2.3 **最关键的一条：postProcess 位**

```
functionBits 的 byte3（最高字节）：
  0x40 → 只渲染 UI 标记，模型描边不出现
  0xC0 → 渲染模型描边（bit31 = postProcess）

本版本 row 0~102 全扫描结果：
  只有 row 50 的 byte3 == 0xC0
  row 28 是 0x40，但因为走「友方原生分支」例外，也能渲染
  row 82 / 70 / 63 全部 0x40，模型描边不出现
```

---

## 三、关键偏移（本版本）

### 3.1 实体侧

| 偏移 | 类型 | 名称 | 备注 |
|---|---|---|---|
| `+0x330` | int | `m_iHealth` | 倒地时为 0 |
| `+0x340` | int | `m_iTeamNum` | **gather 门槛** |
| `+0x18C` | int | `m_shieldHealth` | |
| `+0x190` | int | `m_shieldHealthMax` | |
| `+0x470` | int | `m_iMaxHealth` | |
| `+0x698` | byte | `m_lifeState` | 倒地/死亡时读到 2 |
| `+0x27A8` | byte | `m_bleedoutState` | **实测对倒地恒为 0，不可用** |
| `+0x1F78` | vec3 | 相机位置 | ⚠ 远程实体读不到 |
| `+0x1F84` | vec3 | 视角 | |
| `+0x376C` | vec3 | 世界坐标 | ⚠ 只对本地玩家有效 |
| `+0x0978` | vec3 | 世界坐标（候选1） | `ReadEntPos` 优先尝试 |
| `+0x7830` | vec3 | 世界坐标（候选2） | |

**位置读取必须用 `ReadEntPos()`**：依次尝试 `0x978 → 0x7830 → 0x376C`，每个都做数值合理性校验（非 NaN、坐标范围内、不是接近原点的伪值）。

### 3.2 高亮结构（`DT_HighlightSettings`）

| 偏移 | 类型 | 名称 |
|---|---|---|
| `+0x1D4` | uint | `m_highlightTeamIndex` |
| `+0x1E4` | uint | `m_highlightTeamBits` |
| `+0x2A0` | u8×4 | `m_highlightGenericContexts` |
| `+0x2A8` | uint | `m_highlightFocused` |
| `+0x2AC` | float | `m_highlightFadeDuration` |
| `+0x2B4` | uint | `m_highlightFadeParity` |
| `+0x2B8` | uint | 未知状态位 |

### 3.3 样式行结构（stride `0x34` = 52 字节）

| 偏移 | 类型 | 名称 | 说明 |
|---|---|---|---|
| `+0x00` | uint32 | `functionBits` | byte0=insideFunc, byte1=outsideFunc, byte2=radius, byte3: bit6=state, bit30=shouldDraw, bit31=postProcess |
| `+0x04` | float | `color.R` | 0.0~1.0 |
| `+0x08` | float | `color.G` | |
| `+0x0C` | float | `color.B` | |
| `+0x10` | float | `color2.R` | TingCPP 定义为第二组颜色 |
| `+0x14` | float | `color2.G` | |
| `+0x18` | float | `color2.B` | |
| `+0x1C` | float | `nearFade` | |
| `+0x20` | float | `farFade` | |
| `+0x24` | uint | `focusedInside` | |
| `+0x28` | uint | `focusedOutside` | |
| `+0x2C` | uint | `flags` | |
| `+0x30` | uint | `visibility` / `DrawFunc` | 见 3.4 |

### 3.4 visibility 枚举

```
0 = NONE
1 = FORCE_ON
2 = ALWAYS          ← 穿墙
3 = OCCLUDED
4 = FULL_VIEW
5 = LOS
6 = LOS_ENTSONLYCONTENTSBLOCK
7 = LOS_ENTSONLY_BLOCKSCAN
8 = ?               （row 50 用的值，枚举范围外，实测穿墙）
```

### 3.5 关键行数据（本版本实测）

| 行 | functionBits | byte3 | color | visibility | 用途 |
|---|---|---|---|---|---|
| **28** | `0x40408C8B` | 0x40 | (0.64, 0.86, 0.69) | 0 | 队友原生蓝色描边 |
| **50** | `0xC040670F` | **0xC0** | (1.0, 0.1, 0.0) | 8 | **唯一可用于模型描边的行** |
| 70 | `0x40207992` | 0x40 | (1.0, 0.8, 0.24) | 2 | 只有 UI 标记变色 |
| 82 | `0x40407992` | 0x40 | (1,0,0) | 2 | 不渲染 |

**穿墙行全表（visibility=2）**：30 / 31 / 32 / 45 / 68 / 70 / 82 —— 全部 byte3 = 0x40，模型描边都渲染不出来。

---

## 四、可复现步骤

### 4.1 环境准备

```
1. kdmapper 映射 bin/mdump.sys（必须在游戏启动前，EAC 起来后映射会失败）
2. 启动 Apex → 进对局
3. 不需要启动 overlay（纯内存写入方案）
```

### 4.2 全自动流程（推荐）

```
进对局后驱动自动执行：
  FindLocal       → 识别本地玩家（相机 + 脚底坐标空间特征）
  读我方队伍号     → 从本地实体 +0x340
  Scan32          → 堆内搜 0xC040670F 定位全局表（约 122~134 秒）
  GlowSysTick     → 每 240ms 刷新一次全部玩家实体
```

日志示例：

```
[mdump] findlocal slots=65536 nonnull=7436 candidates=3 good=1
[auto] 我方队伍 = 2
[auto] 扫描高亮表（仅一次）...
[auto] 表基址 = 0x29496154  扫描耗时 133996 ms
[auto] 已自动开启 team=2 maxDist=300米
[glowsys] pass=336 已写=2 已就绪=21 队友=2 距离外=4 限流=0
```

### 4.3 主循环每 240ms 做的事

```c
枚举 C_Player
  → 校验 vtable == 玩家类 vtable
  → 校验 team ∈ 1~60、hp ∈ 0~200
  → 距离过滤（默认 300 米）
      超出 → 还原原始队伍号（防止残留蓝色描边）→ 跳过
  → 队友 → 跳过，保持原生
  → 读取当前 contexts/focused/fade
      三项都正确 → 本轮完全不写
      否则 → 一次性写 0x2A0~0x2B7 共 0x18 字节
  → 单轮最多写 24 个实体，实体间间隔 2ms
```

---

## 五、靶场为什么不行

**结论：训练场假人（`CPracticeDummy`）无法用于验证。**

实测：

| 组 | 配置 | 结果 |
|---|---|---|
| A | contexts[0]=28, focused=1 | 无描边 |
| B | contexts[1]=28, focused=2 | 无描边 |
| C | contexts[0]=8, focused=1 | 无描边 |

假人的红色穿墙剪影是 `CPracticeDummy` 类内置的渲染标记，与 `DT_HighlightSettings` 无关。

**→ Glow 只能在正式对局、对真实 `C_Player` 验证。**

---

## 六、踩过的坑（重要）

### 6.1 方向性错误

| # | 错误认知 | 实际情况 |
|---|---|---|
| 1 | `contexts[0]` 是描边行 | **`contexts[1]` 才是** |
| 2 | `+0x10~+0x18` 是 param1 | TingCPP 定义为 **color2** |
| 3 | 队伍过滤在 `flags` 字段 | `flags=0`，不在那里 |
| 4 | `visibility=2` 单独改能解除限制 | 会触发引擎断言崩溃 |
| 5 | 写完立即生效 | 需要 parity 翻转 |
| 6 | 假人被 gather 硬排除 | 部分成立，但其红剪影来自别的系统 |
| 7 | 改 m_iTeamNum 会锁死蓝色分支 | **不成立**，row 50 照样能渲染 |
| 8 | 复制行可以用 | **引擎只认原生 0~102 行** |
| 9 | row 82 是最好的敌人行（社区资料） | **本版本不渲染，只有 row 50 可以** |

### 6.2 技术性 bug（都已修复）

| # | 问题 | 影响 |
|---|---|---|
| 1 | `RtlStringCchVPrintfA` 不支持 `%f` | 所有浮点输出变成字面 `f` |
| 2 | `%lu` 的 `l` 修饰符内核不认 | 计数输出成字面 `u` |
| 3 | `MemRead` 返回 NTSTATUS 被当布尔 | 校验逻辑恒假 |
| 4 | `findlocal` 每个候选都覆盖 | 选到最后一个垃圾候选 |
| 5 | `findlocal` 只在未设置时缓存 idx | 换局后 ESP `ok=0` |
| 6 | **parity 恒写 0 从不翻转** | **约一半实体不生效** |
| 7 | **每轮无条件重写 24 个实体** | **约 100 次/秒写入，撞上实体回收导致崩溃** |
| 8 | **距离计算直接用 `+0x376C`** | **远程玩家读到 (0,0,0)，距离全算错，glow 完全失效** |
| 9 | **走出范围只停写不还原队伍** | **残留 team=我方 → 显示队友蓝色描边** |
| 10 | `ROW_DOWN = 70` | **row 70 无 postProcess → 回退成蓝色** |
| 11 | 驱动等待超时 30 分钟 | 映射后隔太久启动游戏会失效 |

### 6.3 环境性坑

| # | 问题 | 解决 |
|---|---|---|
| 1 | kmaplog.txt 重启后残留 | 比较日志时间与开机时间 |
| 2 | **kdmapper.exe 被杀软删除** | 重新编译（源码在 `kdmapper/`） |
| 3 | 实体地址 churn 极快 | 扫到必须立刻写 |
| 4 | 高亮表只在对局加载时创建 | 大厅 scan32 会 `hits=0` |
| 5 | `sc_req.txt` 快速连发会丢包 | 每条间隔 2~3 秒并验证日志 |
| 6 | 驱动映射后等待超时 | 已改为 24 小时 |

---

## 七、崩溃模式

### 7.1 观测到的崩溃

```
0x80000003  STATUS_BREAKPOINT   Fault offset 0x2ba2f22
  → 引擎在高亮上下文解析阶段的断言
  触发条件：
    · contexts[N] = 0xFF（非法行号）
    · functionBits 与 visibility 的非法组合
    · 对已回收的实体写入 → 污染相邻结构
```

### 7.2 稳定性改进（已实测有效）

```
① 单次原子写入
   0x2A0~0x2B7 共 0x18 字节一次写完，替代 5~6 次独立写入
   窗口从毫秒级降到微秒级

② 写前重新校验 vtable
   实体已回收（vtable 不匹配）就放弃本次写入

③ 状态未变则完全跳过（最关键）
   读取当前 contexts/focused/fade，三项都正确就不写
   ⇒ 稳态写入量接近 0
   ⇒ 日志从「已写=24」变成「已写=0 已就绪=21」

④ 单轮限流 24 个 + 实体间 2ms 间隔
```

### 7.3 安全规则

```
✓ contexts 只写 0~127 的有效行号
✓ 不只改 visibility 或 functionBits
✓ 改表前先 bak，改完确认再继续
✓ 只用原生行，不复制
```

---

## 八、命令参考

### 8.1 自动 / 开关

```
glowoff            暂停（停止自动初始化 + 停止写内存）
glowon             恢复
glowauto <队伍号>   手动指定队伍并开启
glowsys on T [米]  手动指定队伍与距离（默认 300 米）
glowsys off        停止主循环
```

### 8.2 调色与表操作

```
glowcolor <R> <G> <B>   运行时改 row 50 颜色（0~255），立即生效
glowsetup               把 row 70 改成荧光金（当前 ROW_DOWN 已改 50，此命令基本不用）
bak 0x<addr> <len>      字节级备份
restore                 还原字节级备份
```

### 8.2b 队伍伪装模式（glowspoof）

```
glowspoof 0             不碰队伍字段（敌人进不了高亮列表，看不到）
glowspoof 1             改实体 m_iTeamNum（能穿墙，但污染小队面板 / 小地图 / 大地图）
glowspoof 2             改高亮条目的 m_highlightTeamIndex(+0x1D4)
                        / m_highlightTeamBits(+0x1E4)，复制本地玩家的值
                        ❌ 已实测无效（2026-12-02）：
                           本地玩家与敌人的这两个字段本来就都是 -1 / 0，
                           写入等于空操作。它们是后置过滤器，
                           不参与「友方 / 敌方」渲染分支的选择。
```

**结论：必须改 `m_iTeamNum`，没有干净替代方案。**
`m_iTeamNum` 被高亮管线 / 小队面板 / 小地图 / 大地图四者共用，
所以 UI 污染是这个方案的必然代价。

**字段归属是关键**：`m_iTeamNum` 属于 `DT_BaseEntity`，被小队面板 / 地图共用；
`m_highlightTeamIndex/Bits` 属于 `DT_HighlightSettings`，只有高亮 selector 读。

**为什么 functionBits 单独改不出穿墙**：引擎先按队伍关系选渲染分支
（友方 = 穿墙，敌方 = 深度测试），然后才应用 functionBits。
物资是中立的、不走队伍判定，所以改 functionBits 就能穿墙；人物不行。

### 8.3 诊断

```
findlocal                  扫描识别本地玩家 → sc_findlocal.txt
setlocal <idx> <ser>       手动指定
ent 0x<vtable>             枚举指定类全部实体 → sc_ents.txt
hptest 0x<实体>             血量/队伍/位置 → sc_hp.txt
glowfields 0x<实体>         dump 高亮结构 → sc_glowfields.txt
near [米]                  列出附近敌人的距离/高度差 → sc_near.txt
findptrs 0x<值>            在模块 PE 可写段里找指针 → sc_findptrs.txt（本版本 sections=0，已失效）
dumpblk 0x<addr> <len>     导出内存块 → sc_dump.txt
scan32 0xC040670F          堆内搜值定位全局表 → sc_scan32.txt
xref 0x<基址> <十进制长度> 0x<值>
                           在指定区域找 8 字节值 → sc_xref.txt（单次上限 64MB）
find32 0x<值32>            全内存扫 dword，范围 64GB → sc_findval.txt
find64 0x<值64>            全内存扫 qword → sc_findval.txt
p 0x<addr>                 读 8 字节 → 日志 first8
w 0x<addr> <连续hex>       写字节（字节间不能有空格）
```

### 8.3b 批量原语（用户态用）

```
rdm <n> <addr> <len> ...   批量读，一次往返读多段 → sc_rd.bin
                           格式：[magic 'RD01'][n][len1][data1]...
                           单段上限 2MB，总缓冲 4MB，最多 128 段
wrm <n> <addr> <hex> ...   批量写，一次往返写多处
ang <nonce> 0x<实体>       单次读视角（调试用；常驻推送见下）

sc_ang.bin 由 AngPushThread 每 8ms 主动写：
  [nonce u32][pitch f32][yaw f32][camX f32][camY f32][camZ f32]  共 24 字节
  实测 100Hz（驱动启动时调 ExSetTimerResolution(5000, TRUE) 提高定时器粒度）
```

---

## 九、副作用与风险

### 9.1 小队面板与地图污染（**这套方案的内建代价**）

`m_iTeamNum` 被四个系统共用：高亮管线 / 小队面板 / 小地图 / ReconScan。

**小队面板**：

```
· 每个被伪装的敌人都往面板里加一条（3 条 → 10~30 条）
· 条目颜色、边框、血条样式与真队友完全一致，无法区分
· 敌人进出 300 米时条目动态出现/消失
· 真队友被挤到中间
```

**地图**：

```
· 被伪装的敌人显示为队友标记（小地图 + 按 M 的大地图）
· 最多同时约 30 个假标记
· 找不到自己的真队友
```

**缓解手段**：距离限制（300 米）可减少数量，但无法根治。
社区确认不存在「只给高亮系统读」的独立队伍字段。

详见 `docs/uc-question-squad-ui.md` 的英文问询稿。

### 9.2 反作弊风险

```
· 实体 RPM 读取（相对低风险）
· 堆内存写入（中等）
· m_iTeamNum 改写（较高，NetVar 异常）
· 全局表写入（高，共享渲染资源）
```

### 9.3 性能

```
· 开局扫描：约 122~134 秒（在 ESP 线程同步执行，期间 ESP 停止）
· 稳态：写入量接近 0，仅每 240ms 枚举 + 校验
· 大厅：FindLocal 退避 30 秒一次，非空指针约 319 个，负载可忽略
```

---

## 十、已知限制与后续方向

### 10.1 已知限制

```
· 开局需等约 2 分钟扫描（在跳伞阶段，不影响游玩）
· 只有 row 50 一行可用，所有敌人同色
· 倒地无法用颜色区分（靠姿势判断）
· 小队面板 / 地图污染无法根治
· 大厅偶有卡顿（已用数据确认非驱动所致）
```

### 10.2 后续方向

```
[ ] RVA 优化：反查全局指针 RVA，把 2 分钟扫描降到毫秒级
    已尝试：模块内未找到指向表基址的指针
    已改进：findptrs 改为只扫 PE 可写数据段
    下次流程：进对局 → 等自动扫描 → glowoff（确认生效）→ findptrs
[ ] 小队面板剔除：找 SquadManager 数组，移除伪装的敌人
[ ] 倒地独立配色：需要找到其他有 postProcess 位的行
[ ] 血条/护甲显示：走 reconScanRUIs 扫描字典
[ ] 模型隐藏/白板：需要找 m_fEffects（EF_NODRAW 0x20）
```

---

## 十一、快速上手（TL;DR）

```
① kdmapper 映射 bin/mdump.sys（游戏启动前）
② 启动 Apex，进对局
③ 等约 2 分钟（跳伞阶段自动扫描）
④ 完成。300 米内敌人橙色穿墙描边
```

换颜色：

```
glowcolor 255 0 0       纯红
glowcolor 255 242 102   荧光金
glowcolor 0 255 255     青色
```

调节距离：

```
glowsys on <队伍号> 200    200 米
glowsys on <队伍号> 400    400 米
```

---

## 十二、物品类高亮速查（详见 ROW-MAP.md）

### 12.1 与玩家的机制差异

| | 玩家 | 物品 / 武器 / 假人 |
|---|---|---|
| 行号决定 | 实体 `contexts[1]` | **引擎按类型自动绑定** |
| 改实体 contexts | 有效 | **完全无效** |
| 改全局行颜色 | 影响同行所有实体 | **有效，立即生效** |
| 需要队伍伪装 | 是 | 否 |
| 需要 parity 翻转 | 是 | 否 |

### 12.2 行号速查

```
row 20  世界武器（枪架 / 地上枪）
row 27  五级 / 金色光束武器
row 54  空投武器（= 四级）
row 60  三级道具
row 67  二级道具
row 71  子弹
row 79  一级道具
row 80  训练场假人
row 50  玩家友方描边（这条需要队伍伪装 + parity）
```

### 12.3 外观三要素

```
color        (+0x04/08/0C)  内层主色
color2       (+0x10/14/18)  外发光色
byte2        (+0x00)        描边粗细，0xFF 最粗
byte1        (+0x00)        绘制样式 id（0x81 粗 / 0x6E 细 / 0x87 粗）
```

### 12.4 命令

```
lootcolor <类型> <R> <G> <B> [gR gG gB]
rowcolor <行号> <R> <G> <B>
```

### 12.5 唯一限制

```
训练场 / 对局重载会重置所有行的 RGB
⇒ 每次进新关卡要重新执行 lootcolor
```
### 12.6 穿墙的充分条件（重要）

```
只把 byte3 改成 0xC0 不够！
必须整套换成 void_vision 分支：

functionBits = 0x0F 0x67 <radius> 0xC0
               ↑     ↑                  ↑
          inside=15  outside=103   postProcess

实测：
  只改 byte3         → 依然被墙挡住
  整套换成 0F 67 C0  → 立刻穿墙 ✓
  radius 改 0xA0     → 又粗又透墙（半径与穿墙无关）✓
```

**改实体 `contexts` 指向穿墙行 → 对物品类完全无效**：

```
给 152 个武器实体写 contexts=16 → 颜色完全没变
⇒ 引擎按类型/稀有度自动绑定行号
  只能改全局行的 functionBits
```

### 12.7 逐行关闭穿墙

```
想把某一类改回「被墙挡住」：
把该行的 byte3 从 0xC0 改回 0x40
（例如假人只在训练场用，可以关掉穿墙）
```