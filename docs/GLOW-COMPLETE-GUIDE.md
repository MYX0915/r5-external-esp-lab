# Apex Legends DX12 原生高亮（Glow）完整实现指南

> **本文是本项目对 Apex 引擎高亮系统逆向的最终成果记录。**
> 包含：完整机制、可复现步骤、全部命令、踩过的所有坑。
>
> 最后更新：2026-11-29
> 验证环境：`R5pc_r5-310_J40_CL11775409_FSv31_0_2026_11_18` / Windows / RTX 3060

---

## 一、成果概述

### 1.1 已实现的能力

| 能力 | 状态 | 说明 |
|---|---|---|
| 读取/识别本地玩家 | ✅ | 相机 + 脚底坐标空间特征，不依赖全局句柄 |
| 实体枚举 | ✅ | 60 个类、数百实体 |
| ESP 框 / 距离 / 血量 / 护盾 | ✅ | 外部 overlay，DirectComposition，63 fps |
| 全局高亮表定位 | ✅ | 堆内搜 `functionBits` 特征码 |
| 修改样式行颜色 | ✅ | 实测生效 |
| 改变队友描边颜色 | ✅ | 蓝 → 橙红，持续存在 |
| 敌人出描边 | ✅ | 需配合队伍伪装 |
| 敌方进小队面板 | ✅ | 队伍伪装的副产物 |

### 1.2 一句话原理

```
客户端按 m_iTeamNum 判断一个实体是不是「自己人」
  → 是自己人才进入高亮采集（gather）
  → gather 读实体 contexts[1] 指定的样式行
  → 该行的 color / visibility 决定描边外观
```

---

## 二、完整机制

### 2.1 数据流

```
实体 (C_Player)
  ├─ +0x340  m_iTeamNum          ← 队伍身份的判据（gather 门槛）
  └─ +0x2A0  DT_HighlightSettings
       ├─ contexts[0]  0x2A0      上下文槽 0（行索引）
       ├─ contexts[1]  0x2A1      上下文槽 1（行索引）★ 描边用这个
       ├─ contexts[2]  0x2A2
       ├─ contexts[3]  0x2A3
       ├─ focused      0x2A8      位掩码：bit0→槽0，bit1→槽1
       ├─ fadeDuration 0x2AC      float，为 0 则引擎丢弃
       ├─ parity       0x2B4      翻转才触发刷新
       ├─ teamIndex    0x1D4      队伍过滤（-1 = 不限）
       └─ teamBits     0x1E4
                    ↓
        全局高亮表（堆上连续数组，stride 0x34）
          row = contexts[N]
          row + 0x04 / 0x08 / 0x0C   color RGB (float 0~1)
          row + 0x10 / 0x14 / 0x18   param1 参数向量
          row + 0x2C                 flags
          row + 0x30                 visibility
                    ↓
              后处理描边渲染
```

### 2.2 让敌人出现描边的五个必要条件

**缺一不可：**

```
① m_iTeamNum 伪装成我方队伍      否则 gather 阶段直接剔除
② contexts[1] 指向有效样式行      决定用哪一行的样式
③ focused 置位                   激活对应槽位
④ fadeDuration != 0              为 0 引擎丢弃
⑤ parity 翻转                    通知引擎刷新（不翻则变更不生效）
```

**第 ⑤ 条最容易被忽略**，很多人在这一步失败。

---

## 三、关键偏移（本版本）

### 3.1 实体侧

| 偏移 | 类型 | 名称 | 备注 |
|---|---|---|---|
| `+0x330` | int | `m_iHealth` | |
| `+0x340` | int | `m_iTeamNum` | **gather 门槛**，NetVar 会被服务器刷回 |
| `+0x18C` | int | `m_shieldHealth` | |
| `+0x190` | int | `m_shieldHealthMax` | |
| `+0x470` | int | `m_iMaxHealth` | |
| `+0x698` | byte | `m_lifeState` | |
| `+0x376C` | vec3 | 世界坐标 | ⚠ `0x170` 在本版本无效 |
| `+0x1F78` | vec3 | 相机位置 | |
| `+0x1F84` | vec3 | 视角 | |
| `+0x27A8` | byte | `m_bleedoutState` | 倒地状态 |

### 3.2 高亮结构（`DT_HighlightSettings`）

| 偏移 | 类型 | 名称 |
|---|---|---|
| `+0x1D4` | uint | `m_highlightTeamIndex` |
| `+0x1E4` | uint | `m_highlightTeamBits` |
| `+0x2A0` | u8×4 | `m_highlightGenericContexts` |
| `+0x2A8` | uint | `m_highlightFocused` |
| `+0x2AC` | float | `m_highlightFadeDuration` |
| `+0x2B4` | uint | `m_highlightFadeParity` |
| `+0x2B8` | uint | 未知状态位（队友为 1） |

### 3.3 样式行结构（stride `0x34` = 52 字节）

| 偏移 | 类型 | 名称 | 说明 |
|---|---|---|---|
| `+0x00` | uint32 | `functionBits` | byte0=insideFunc, byte1=outsideFunc, byte2=radius, bit30=shouldDraw, bit31=postProcess |
| `+0x04` | float | `color.R` | 0.0~1.0 |
| `+0x08` | float | `color.G` | |
| `+0x0C` | float | `color.B` | |
| `+0x10` | float | `param1[0]` | ⚠ **不是颜色**，效果参数 |
| `+0x14` | float | `param1[1]` | |
| `+0x18` | float | `param1[2]` | |
| `+0x1C` | float | `nearFade` | |
| `+0x20` | float | `farFade` | |
| `+0x24` | uint | `focusedIn` | |
| `+0x28` | uint | `focusedOut` | |
| `+0x2C` | uint | `flags` | |
| `+0x30` | uint | `visibility` | 见 3.4 |

### 3.4 已知样式行（本版本实测）

| 行 | functionBits | color | param1 | visibility | 用途 |
|---|---|---|---|---|---|
| **28** | `0x40408C8B` | (0.64, 0.86, 0.69) 浅青 | (0,0,0) | **0** | **队友蓝色描边** |
| **50** | `0xC040670F` | (1.0, 0.1, 0.0) 橙红 | (0.5, 600, 1000) | **8** | 自视效果（void_vision_self） |
| 61 | `0xC040670F` | (1.0, 0.1, 0.0) | (1, 3000, 8000) | 8 | void_vision_structure |

**重要**：`functionBits` 相同不代表效果相同，`param1` 才是区分点（行 50 与行 61 就是例子）。

### 3.5 visibility 枚举

```
0 = NONE
1 = FORCE_ON
2 = ALWAYS          （文档说穿墙，但实测配合 row50 会崩）
3 = OCCLUDED
4 = FULL_VIEW
5 = LOS
6 = LOS_ENTSONLYCONTENTSBLOCK
7 = LOS_ENTSONLY_BLOCKSCAN
8 = ?               （队友描边行用的值，枚举范围外）
```

---

## 四、可复现步骤

### 4.1 环境准备

```
1. kdmapper 映射驱动（必须在游戏启动前，EAC 起来后映射会失败）
   驱动: bin/mdump.sys
2. 启动 overlay: bin/overlay.exe
3. 启动 Apex → 进入对局（靶场不行，见第五节）
```

### 4.2 每局必做：识别本地玩家

```
findlocal
```

输出示例：

```
idx=285 inst=0xF0D800A0 ser=1 hp=100 team=2
cam=(-33138.44, 9064.79, 5366.30)
org=(-33140.84, 9057.31, 5304.62) dz=61.68
```

**判据**：`cam` 与 `org` 的 XY 几乎相同、Z 差 50~70、hp=100、唯一候选。

驱动会自动缓存该索引，ESP 随即恢复（`esp tick ok=1`）。

> ⚠ 每局 `idx` / `ser` 都会变，必须重跑。

### 4.3 枚举玩家实体

```
ent <玩家vtable>
```

玩家 vtable = `module_base + 0x30C1150`。

`module_base` 从 `kmaplog.txt` 的 `esp loop start, module=0x...` 取。

### 4.4 区分敌我

```
hptest 0x<实体>
```

读 `m_iTeamNum`：与我方相同 = 队友，不同 = 敌人。

### 4.5 应用高亮（单实体）

```
glowhit 0x<实体> 50
```

自动完成：备份 → 写 5 个字段 → 回读校验 → 打印提示。

### 4.6 全图应用（推荐）

一次写入 24 字节覆盖全部字段：

```
w 0x<实体+0x2A0> 3232FF083232FF08030000000000803F0000000001000000
```

字节分解：

```
32 32 FF 08    contexts[0]=50, contexts[1]=50, [2]=FF, [3]=08
32 32 FF 08    （镜像副本，引擎会同步）
03 00 00 00    focused = 3 (bit0|bit1)
00 00 80 3F    fadeDuration = 1.0f
00 00 00 00    （填充）
01 00 00 00    parity = 1
```

配合队伍伪装：

```
w 0x<实体+0x340> 02000000        // m_iTeamNum = 我方队伍号
```

**顺序**：先写 team，再写高亮。

### 4.7 观察

```
立即观察即可（本轮实测确认会持续高亮）
如果没变化：对目标造成伤害触发 gather，等 10 秒
```

---

## 五、靶场为什么不行

**结论：训练场假人（`CPracticeDummy` / `CTrainingDummy`）无法用于验证。**

实测数据：

| 组 | 配置 | 结果 |
|---|---|---|
| A | contexts[0]=28, focused=1 | 无描边 |
| B | contexts[1]=28, focused=2 | 无描边 |
| C | contexts[0]=8, focused=1 | 无描边 |

假人的红色穿墙剪影是 **`CPracticeDummy` 类内置的渲染标记**，与 `DT_HighlightSettings` 无关。写入该结构体不会产生描边，某些情况下还会覆盖掉原有红剪影。

**→ Glow 只能在正式对局、对真实 `C_Player` 验证。**

---

## 六、踩过的坑（重要，避免重复）

### 6.1 方向性错误

| # | 错误认知 | 实际情况 | 代价 |
|---|---|---|---|
| 1 | `contexts[0]` 是描边行 | **`contexts[1]` 才是** | 前几轮全部无效 |
| 2 | `+0x10~+0x18` 是第二组颜色 color2 | **是 `param1` 效果参数** | 覆盖它会破坏效果 |
| 3 | 队伍过滤在 `flags` 字段 | `flags=0`，不在那里 | — |
| 4 | `visibility=2` 可以解除限制 | **配 row50 会触发引擎断言崩溃** | 崩了 3 次 |
| 5 | 写完立即生效 | **需要事件触发 gather** | 导致第 145 节错误结论 |
| 6 | 假人被 gather 硬排除 | 部分成立，但其红剪影来自别的系统 | — |

### 6.2 技术性 bug

| # | 问题 | 影响 | 修复 |
|---|---|---|---|
| 1 | `RtlStringCchVPrintfA` 不支持 `%f` | **所有浮点输出变成字面 `f`**，cam/颜色/param1 全部不可信 | 手写 `F2S()` 转字符串 |
| 2 | `%lu` 的 `l` 修饰符内核不认 | 计数输出成字面 `u` | 32 位转换时剥离 `l` |
| 3 | `MemRead` 返回 NTSTATUS 被当布尔 | 校验逻辑恒假，`drawOk` 永远 0 | 用 `NT_SUCCESS()` |
| 4 | `findlocal` 只在未设置时缓存 idx | 换局后仍用旧 index，ESP `ok=0` | 改为每次覆盖 |
| 5 | `scan32` 扫到旧进程内存 | 表地址失效 | 游戏重启后必须重跑 scan32 |

### 6.3 环境性坑

| # | 问题 | 现象 | 解决 |
|---|---|---|---|
| 1 | kmaplog.txt 重启后残留 | `start-all.ps1` 误判「已映射」跳过映射 | 比较日志时间与开机时间 |
| 2 | overlay 点击穿透失效 | 全屏区域无法点击 | `WS_EX_LAYERED` + `SetLayeredWindowAttributes` |
| 3 | PSO 缓存只在正常退出时写入 | 每次启动重编译着色器 | 永远用游戏内菜单退出，不要强杀 |
| 4 | 实体地址churn 快 | 几分钟后就失效 | 枚举后立即操作 |

### 6.4 PowerShell 陷阱

| 陷阱 | 说明 |
|---|---|
| `[uint64]0xAD4E5060` | 溢出成负数 → 用 `[Convert]::ToUInt64("AD4E5060",16)` |
| 函数名 `H` / `RD` | 撞内置别名（`h`=Get-History, `rd`=Remove-Item）→ 换名 |
| `"{0,-12:X}"` | 格式串非法 → 用 `{0:X}` |

---

## 七、崩溃模式

### 7.1 两种触发断言的操作

```
1. functionBits=0xC040670F + visibility=2       （非法组合）
2. contexts[N] = 0xFF                           （非法行号）
```

**崩溃码**：`0x80000003`（STATUS_BREAKPOINT，`int 3` 断言）
**崩溃偏移**：`0x2ba2f22`（两次崩溃完全相同，说明校验逻辑集中在同一函数）

### 7.2 后果

```
· 游戏立即崩溃
· psoCache.pso 不更新 → 下次启动重新编译着色器（几分钟）
· 已写入的实体/表改动全部丢失
```

### 7.3 安全规则

```
✓ contexts 只写 0~127 的有效行号
✓ 不只改 visibility 或 functionBits
✓ 改表前先 bak，改完确认再继续
✓ 只改连续的数值字段（颜色、fade 距离）
```

---

## 八、命令参考

### 8.1 本地玩家

```
findlocal              # 扫描识别本地玩家（相机+脚底特征），自动缓存
setlocal <idx> <ser>   # 手动指定（换局后如果自动识别失败）
```

### 8.2 实体

```
ent 0x<vtable>         # 枚举指定类的全部实体 → sc_ents.txt
cla                    # 类普查：按 vtable 分组统计 → sc_classes.txt
hptest 0x<实体>         # dump 血量/队伍/位置等字段 → sc_hp.txt
findteam <team>        # 按团队号扫实体 → sc_findteam.txt
glowfields 0x<实体>     # dump 高亮结构 0x1C0~0x2C7
```

### 8.3 高亮

```
glowhit 0x<实体> <row>  # 一键应用高亮模板（自动备份+校验）
restoree                # 还原实体高亮字段
einfo                   # 查看实体备份内容
glow <0x实体> <row>     # 简易版，持续每 tick 维持（无备份）
glowoff                 # 关闭维持
```

### 8.4 全局表

```
scan32 0xC040670F          # 堆内搜行 50 特征码 → 表基址
tabedit.ps1 -Base 0x... -Row 28 -Action dump     # 读整行
tabedit.ps1 -Base 0x... -Row 28 -Action green    # 备份+改颜色
tabedit.ps1 -Action restore                      # 还原表
bak 0x<addr> <len>         # 字节级备份
restore                    # 还原字节级备份
```

### 8.5 内存读写

```
p 0x<addr>             # 探测 64 字节（status + first8）
w 0x<addr> <hexbytes>  # 写入
r / q                  # 其它读取
possel / locsel / glowsel  # 运行时切换偏移
```

---

## 九、副作用与风险

### 9.1 队伍伪装的副作用

```
1. 敌人被客户端当成队友
   → 进入小队面板（左侧显示敌人名字）← 意外的好处
   → ESP 敌我识别失效（全变队友色）
   → UI 可能异常

2. m_iTeamNum 是 NetVar
   → 服务器周期性刷回
   → 需要持续重写才能保持

3. 无法通过 m_iTeamNum 区分敌我
   → 需在驱动侧缓存一份原始队伍值
```

### 9.2 反作弊风险

```
· 实体 RPM 读取（相对低风险）
· 堆内存写入（中等风险）
· 全局表写入（较高，共享渲染资源）
· m_iTeamNum 改写（较高，NetVar 异常）
· 崩溃会留下 dump 文件
```

### 9.3 稳定性

```
· 每次崩溃丢 psoCache，代价是几分钟重编译
· 实体地址 churn 快，需即时操作
· 表地址每次启动变化，需重新 scan32
```

---

## 十、后续优化方向

### 10.1 消除队伍伪装（优先级最高）

**目标**：让敌人出描边但不改 `m_iTeamNum`。

```
思路：遍历全局表 row 0~127
     找 visibility != 8 且不需要队伍匹配的行
     用那种行可能不需要伪装
```

### 10.2 分离渲染与逻辑的队伍判据

```
驱动侧缓存每个实体的原始 m_iTeamNum
ESP 用缓存值判断敌我（准确）
渲染用伪装值（出描边）
```

### 10.3 热键控制

```
F 键：切换「全员伪装 + 描边」开/关
关闭时还原 m_iTeamNum
```

### 10.4 自定义颜色

```
改表的 color 字段（已实测可行）
或用 contexts[1] 指向自建的绿色/紫色行
```

### 10.5 稳定性

```
· 持续重写 m_iTeamNum（因为 NetVar 会被刷回）
· 检测实体地址失效并自动重新枚举
```

---

## 十一、文件清单

```
inject-kit/
  test/mdump.c               驱动源码
  bin/mdump.sys              编译产物（81920 字节）
  bin/overlay.exe            DirectComposition overlay
  overlay/overlay.c          overlay 源码
  overlay/dc_render.cpp      D3D11 + DComp 渲染
  build-sc.cmd               驱动编译脚本
  build-overlay.cmd          overlay 编译脚本
  start-all.ps1              一键启动（映射驱动 + overlay）
  sc-send.ps1                驱动请求发送
  tabedit.ps1                全局表行编辑（带备份）
  readtab.ps1                表行读取
  verify.ps1                 一键校验（偏移/骨骼/血量/高亮）
  quickcheck.ps1             基线采样

refs/
  apex-offsets-latest.txt    本版本全量偏移表
  deepwiki-esp/              UC 高亮帖 + 骨骼 Wiki
  haeryz/                    Haeryz 外部驱动参考

docs/
  GLOW-COMPLETE-GUIDE.md     本文
  highlight_reference.md     UC 原文摘录
```

---

## 十二、快速上手（TL;DR）

```
① kdmapper 映射 bin/mdump.sys（游戏启动前）
② 启动 bin/overlay.exe
③ 启动 Apex，进入对局
④ cd inject-kit
⑤ .\sc-send.ps1 后发 findlocal，拿到 idx/ser
⑥ 发 setlocal <idx> <ser>
⑦ 算玩家 vtable = module + 0x30C1150
⑧ 发 ent 0x<vtable>，拿实体列表
⑨ 对每个实体：
     w 0x<ent+0x340> 02000000
     w 0x<ent+0x2A0> 3232FF083232FF08030000000000803F0000000001000000
⑩ 看画面 → 敌人橙红描边 + 进小队面板
```

**关键**：第 ⑨ 步的两条写入，缺任何一条都不生效。
