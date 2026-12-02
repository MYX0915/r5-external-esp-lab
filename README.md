# r5-external-esp-lab

Apex Legends（Steam / `r5apex_dx12.exe`，DX12）**外部内存研究工程**。

当前主线是**纯内存写入方案**：通过 kdmapper 映射的内核驱动改写实体高亮字段，让引擎自己渲染敌人描边。
不使用 overlay，不注入 DLL。

所有结论都附实测数据（探针状态码 / 差分采样 / 逐实体回读），不做猜测；已证伪的路径也完整保留。

---

## 当前能力

| 能力 | 状态 | 说明 |
|---|---|---|
| **全自动初始化** | ✅ | 启动驱动 + 启动游戏后全自动，无需任何手动操作 |
| **敌人橙色模型描边** | ✅ | 300 米内，穿墙可见 |
| **队友原生蓝色描边** | ✅ | 零干预，保持游戏原生 |
| **走出范围自动还原** | ✅ | 敌人离开 300 米后恢复真实队伍号 |
| **物资 / 武器分级描边** | ✅ | 9 种类型独立配色，双层轮廓（内层实色 + 外发光），**全部穿墙** |
| **训练场可验证描边** | ✅ | 假人用 row 80，不用排队进对局 |
| **手雷高抛自动瞄准** | ✅ | 100Hz 视角反馈 + C 代理闭环注入，按住 Shift+左键自动抬到解算仰角，多轮 100 伤害验证 |
| **准星自动锁目标** | ✅ | 按当前 yaw 选方位角最近的实体，偏差 0~1° |
| **不污染 UI 的队伍伪装** | ⏳ 待验证 | `glowspoof 2`：写 `m_highlightTeamIndex/TeamBits` 而非 `m_iTeamNum` |
| 外部 overlay（旧方案） | 可用但已弃用 | 代码保留，默认不启动 |
| 骨骼 / 头顶血条 | ⏳ 待续 | 血条已确认是 RUI 脚本实例，见主文档第 178/183/184 节 |

---

## 仓库结构

```
test-game/
├── README.md                          本文件
├── Javelin-B方向-资料与问题清单.md      主体文档（169 节，全部偏移与证伪记录）
├── inject-kit/                        当前主线：驱动 + 命令脚本
│   ├── test/mdump.c                   常驻内核驱动源码
│   ├── bin/mdump.sys                  驱动编译产物
│   ├── overlay/                       旧版 overlay（保留，默认不启动）
│   ├── lib/drv.ps1                    驱动原语层（rdm / wrm / ang 推送）
│   ├── lib/game.ps1                   游戏逻辑层（实体枚举 / 字段批量读 / vtable 过滤）
│   ├── nade-agent.cmd / .ps1         手雷自动抬角（C 代理版，推荐）
│   ├── nade-assist.cmd / .ps1        手雷自动抬角（旧 PowerShell 版，仅排查用）
│   ├── test/naim.c                    C 瞄准代理源码
│   ├── bin/naim.exe                   编译产物
│   ├── build-naim.cmd                 naim.exe 构建
│   ├── sc-send.ps1                    驱动命令发送
│   ├── start-all.ps1 / 启动.cmd        一键启动
│   ├── setup-match.ps1                开局准备
│   ├── apply-glow.ps1                 全图一次性应用
│   ├── tabedit.ps1 / readtab.ps1      全局表行编辑
│   └── build-sc.cmd                   驱动构建
├── docs/                              文档
│   ├── GLOW-COMPLETE-GUIDE.md         高亮系统完整实现指南
│   ├── highlight_reference.md         UC 原文摘录 + 实测对照
│   ├── uc-question-squad-ui.md        UI 污染问题的英文问询稿
│   ├── images/                        关键验证截图（4 张）
│   └── archive/                       历史文档（注入时代 / 反作弊分析）
├── kdmapper/                          驱动映射器（源码 + 编译产物）
├── refs/                              参考资料（偏移表、社区文章、Squirrel 脚本）
│   ├── apex-offsets-latest.txt
│   ├── haeryz/  echo_apex/  deepwiki-esp/
│   └── squirrel/                      Squirrel 脚本源码（VPK 数据已清理）
├── dse-kit/                           阶段一：内核分析脚本（已搁置，历史）
├── tools/                             杂项 PE / dump 分析工具
└── r5repo/                            r5flowstate SDK（独立仓库，已被 gitignore）
```

**体积说明**：清理后约 307 MB，其中 `r5repo/` 占 228 MB（独立仓库，不纳入本仓库版本管理）。

---

## 架构

```
┌─────────────────────────────────────────┐
│ 用户态（所有游戏逻辑，改完重启脚本即生效）  │
│   lib/drv.ps1   原语封装                  │
│   lib/game.ps1  实体枚举 / 字段读取        │
│   *.ps1         各功能脚本                │
└──────────┬──────────────────┬────────────┘
           │ rdm / wrm 命令    │ 读 sc_ang.bin（0.3ms）
           ▼                  ▲ 每 8ms 推送一次
┌─────────────────────────────────────────┐
│ 驱动 mdump.sys（kdmapper 映射，126 KB）   │
│   rdm  批量读（一次往返读多段）            │
│   wrm  批量写（一次往返写多处）            │
│   ang  推送 [nonce][pitch][yaw][camXYZ]  │
└──────────┬──────────────────────────────┘
           │ MmCopyVirtualMemory
           ▼
      r5apex_dx12.exe（引擎自己渲染描边）
```

**设计原则：驱动只做原语，逻辑全在用户态。**

kdmapper 映射的无签名驱动无法卸载，任何驱动改动都要重启系统。
把逻辑搬出来后，改功能只需重启 PowerShell 脚本。

代价是每次 `rdm`/`wrm` 有 30~60ms 往返，所以两个原语都设计成**批量**：
一次读完整个实体数组（2MB），一次写完所有高亮字段。

**高频路径留在驱动**：`ang` 推送线程每 8ms 主动写视角+相机，
用户态只读文件（0.3ms），实测 100Hz。这是唯一不需要往返的数据通道。

驱动内部有四个线程：

```
Waiter         等游戏进程（超时 24 小时）→ 找到后进入常驻
EspLoop        60fps：定位本地玩家 → 自动初始化 → 每 240ms 跑一轮高亮写入
ReqLoop        轮询 sc_req.txt，执行 rdm / wrm / 调试命令
AngPushThread  每 8ms 推送视角与相机到 sc_ang.bin
```

驱动无设备对象、无 IOCTL，全部走文件 IPC（`C:\ProgramData\`），减少暴露面。

---

## 核心机制

引擎只对「同队实体」渲染模型描边。所以要让敌人出描边，必须五件事同时成立：

```c
① m_iTeamNum(+0x340)              = 我方队伍号   // 否则不进高亮采集
② contexts[0]/[1](+0x2A0/+0x2A1)  = 50          // 必须有 postProcess 位的行
③ focused(+0x2A8)                 = 3
④ fadeDuration(+0x2AC)            = 1.0f
⑤ parity(+0x2B4)                 ^= 1           // 行号变了才翻转
```

**最关键的一条**：`functionBits` 的最高字节（byte3）的 bit31 = postProcess。
只有带这一位的行才会渲染模型描边，否则只改 UI 标记颜色。

本版本 row 0~102 全扫描：**只有 row 50（`0xC040670F`，byte3 = 0xC0）符合**。

详细机制见 [`docs/GLOW-COMPLETE-GUIDE.md`](docs/GLOW-COMPLETE-GUIDE.md)。

---

## 已验证偏移（本版本）

### 实体侧

| 项目 | 偏移 | 备注 |
|---|---|---|
| 实体数组（stride 0x20） | `模块 + 0x6B515D8` | 实测，census 返回 57~60 个 C_Player |
| 相机位置 | `实体 + 0x1F78` | 实测 |
| 视角角度 | `实体 + 0x1F84` | 实测 |
| 世界坐标（通用） | `实体 + 0x978` | **差分法实测，`ReadEntPos` 优先尝试** |
| 世界坐标（候选） | `实体 + 0x7830` | 候选 |
| 本��玩家坐标 | `实体 + 0x376C` | **仅本地玩家，远程读到 (0,0,0)** |
| `m_shieldHealth` | `+0x18C` | |
| `m_iHealth` | `+0x330` | 倒地时为 0 |
| `m_iTeamNum` | `+0x340` | **高亮 gather 门槛** |
| `m_iMaxHealth` | `+0x470` | |
| `m_lifeState` | `+0x698` | 倒地/死亡读到 2 |
| `m_bleedoutState` | `+0x27A8` | **实测对倒地恒为 0，不可用** |

### 高亮结构（`DT_HighlightSettings`）

| 项目 | 偏移 |
|---|---|
| `m_highlightTeamIndex` | `+0x1D4` |
| `m_highlightTeamBits` | `+0x1E4` |
| `m_highlightGenericContexts[0..3]` | `+0x2A0` |
| `m_highlightFocused` | `+0x2A8` |
| `m_highlightFadeDuration` | `+0x2AC` |
| `m_highlightFadeParity` | `+0x2B4` |

### 全局高亮表

```
stride = 0x34，实测 0~102 行有效
表在堆上，地址随游戏进程变化
模块内找不到指向它的指针（RVA 反查未成功）
⇒ 每次启动需要全堆扫描（约 122~134 秒）
```

---

## 方法论

**差分法定位坐标**

对全实体做两轮间隔采样，筛「三轴独立变化 且 属世界坐标量级」的浮点三元组。
训练场 3 个假人由此定位到 `+0x978`。

**探针判定读失败 vs 真零**

驱动 `p 0x<va>` 直接返回 `MmCopyVirtualMemory` 的 NTSTATUS：

```
probe 0x2493C0001F54  status=0x8000000D   ← 无效地址（不是"真零"）
probe 0x132769820     status=0x00000000   ← 正常
```

**逐实体回读验证**

任何写入后必须回读确认，并区分「字段没写进去」和「写进去了但渲染不生效」。
第 168 节的蓝色描边问题就是靠逐实体 dump `team` + `contexts` 定位的。

---

## 已证伪（避免重复投入）

| 路径 | 结论 |
|---|---|
| Present / Present1 vtable 钩子 | 本版本不走 swapchain vtable，含真实渲染态验证 |
| 复制样式行到空闲槽（row 100+） | 引擎只认原生 0~102 行，副本完全不渲染 |
| row 82 作为敌人行（社区常见推荐） | 本版本 byte3=0x40 无 postProcess，模型描边不渲染 |
| 给 row 70 加 postProcess 位（0x40→0xC0） | 仍不渲染 |
| `m_highlightTeamIndex` / `TeamBits` 单独改 | 只是内部过滤器，不能切换渲染分支 |
| 训练场假人做 glow 验证 | `CPracticeDummy` 红剪影是类内置标记，与高亮系统无关 |
| `m_bleedoutState` 判定倒地 | 对倒地玩家恒为 0 |
| `+0x376C` 读远程玩家坐标 | 只有本地玩家有值，远程读到 (0,0,0) |
| 大厅里 scan32 定位高亮表 | `hits=0`，表只在对局加载时创建 |
| 模块内反查表地址指针 | `hits=0`（仅尝试过整镜像扫描，PE 段限定版未验证） |

---

## 构建与运行

```cmd
:: 驱动（需 VS2022 BuildTools + WDK 26100）
build-sc.cmd mdump

:: C 瞄准代理（需 VS2022 BuildTools）
build-naim.cmd
```

```powershell
# 一键启动（映射驱动，不启动 overlay）
.\启动.cmd

# 手雷自动抬角（推荐 C 代理版）
.\nade-agent.cmd

# 需要旧版 2D 方框时
.\start-all.ps1 -WithOverlay
```

```powershell
# 手动命令示例
. .\sc-send.ps1
Send-Req "near 300`r`n"          # 列出 300 米内敌人的距离
Send-Req "glowcolor 255 0 0`r`n" # row 50 改成纯红
Send-Req "glowoff`r`n"           # 暂停自动初始化
```

```powershell
# 新原语（批量，避免往返开销）
. .\lib\drv.ps1
$r = Drv-ReadBatch @(@{Addr=0x...; Len=0x200000})   # 一次读 2MB
Drv-WriteBatch @(@{Addr=0x...; Bytes=[byte[]](1,0,0,0)})
$a = Drv-Angle                                      # 读推送的视角+相机
```

**注意**：`sc_req.txt` 快速连发会丢包，每条之间间隔 2~3 秒并检查日志确认。
`rdm` / `wrm` 是快速路径（不等 ACK），需要自己轮询输出文件。

---

## 每局流程

```
① 双击 启动.cmd        （映射驱动，必须在游戏启动前）
② 启动 Apex → 排一局
③ 进对局后自动：
     FindLocal  → 识别本地玩家
     读我方队伍  → 从本地实体 +0x340
     Scan32     → 定位全局高亮表（约 2 分钟）
     GlowSysTick → 每 240ms 刷新全部玩家实体
④ 300 米内敌人橙色穿墙描边
```

大厅里驱动会退避到 30 秒试一次 `FindLocal`（非空指针约 319 个，负载可忽略）。

---

## 已知限制

- 开局需等约 2 分钟扫描（跳伞阶段，不影响游玩）
- 敌人描边只有 row 50 一行可用，无法按血量分级着色；物资/武器有 9 种类型可独立配色
- 倒地无法用颜色区分（靠姿势判断）
- 物资 / 武器 / 假人描边全部穿墙，视野内物品多时可能显得杂乱（可逐行把 byte3 从 0xC0 改回 0x40 恢复遮挡）
- **填充与穿墙互斥**：outside=0x68 可开启模型实体填充但会失去穿墙（void_vision_solid 需深度测试）；本项目选择穿墙，维持 outside=0x67
- **小队面板与地图污染**：被伪装的敌人会出现在左侧队友栏和小地图上，且与真队友外观一致，无法区分。这是 `m_iTeamNum` 共用的必然副作用，详见 [`docs/uc-question-squad-ui.md`](docs/uc-question-squad-ui.md)
- 大厅偶有卡顿（已用数据确认非驱动所致：非空指针仅 319 个）
- **驱动无法热更新**：kdmapper 映射的驱动不能卸载，改驱动必须重启系统（这是架构改造把逻辑搬到用户态的原因）
- **游戏进程退出后驱动会失去响应**：需重启系统才能恢复（待排查）
- **rdm/wrm 往返 30~60ms**：全量实体扫描约 2.6 秒，靠缓存（30 秒重建一次）+ 快速刷新（50ms）规避

---

## 后续

1. **小队面板剔除**：找 `SquadManager` 成员数组，移除伪装敌人条目
   或验证 `glowspoof 2`（写 `m_highlightTeamIndex/TeamBits` 而非 `m_iTeamNum`）
2. **头顶血条**：已确认是 RUI 脚本实例，实体 netvar 无法创建
   可行路线：逆向 Squirrel VM 找 `reconScanRUIs`，或调用 `ReconScan_ShowHudForTarget`
   工具 `rui-find.ps1` 已就绪，但需要先修扫描速度（findptrs 损坏、全内存扫描 46~97 秒）
3. **游戏退出后驱动失效**：已确认不是互斥锁死锁，需分线程心跳日志定位
4. **模型隐藏 / 白板**：需要找 `m_fEffects`（`EF_NODRAW` = 0x20）
5. **RVA 优化**：反查全局指针 RVA，把 2 分钟扫描降到毫秒级
6. **绘制样式 id 完整枚举**：已知 0x81 / 0x6E / 0x87 / 0x67 / 0x0F

---

## 说明

纯技术研究与逆向学习记录，仅用于本地离线环境与自建测试。

---

## 脚本说明

### 当前在用

| 脚本 | 用途 |
|---|---|
| `inject-kit\启动.cmd` | 一键启动（提权 → 映射驱动） |
| `inject-kit\start-all.ps1` | 启动逻辑本体；`-WithOverlay` 可启用旧版 2D 方框 |
| `inject-kit\nade-agent.cmd` | **手雷自动抬角（推荐）**：拉起 C 代理 + 选目标 + 算仰角 |
| `inject-kit\nade-agent.ps1` | 上面的本体，算目标 pitch 写入 `sc_target.txt` |
| `inject-kit\bin\naim.exe` | C 瞄准代理：100Hz 反馈闭环，nonce 门控防过冲 |
| `inject-kit\lib\drv.ps1` | 驱动原语层：`Drv-ReadBatch` / `Drv-WriteBatch` / `Drv-Angle` |
| `inject-kit\lib\game.ps1` | 游戏逻辑层：实体枚举 / 字段批量读 / vtable 过滤 / 缓存管理 |
| `inject-kit\nade-assist.cmd` | 手雷旧 PowerShell 版（循环慢，仅排查用） |
| `inject-kit\rui-find.ps1` | 血条 RUI 指针差分定位工具 |
| `inject-kit\rui-diff.ps1` | 实体 dump / 两次 dump 差异对比 |
| `inject-kit\test-usermode-rpm.ps1` | 用户态读取能力测试（已证伪） |
| `inject-kit\sc-send.ps1` | 驱动命令发送（原子写入 + ACK 等待 + 重试） |
| `inject-kit\build-sc.cmd` | 构建内核驱动（VS2022 BuildTools + WDK 26100） |
| `inject-kit\setup-match.ps1` | 开局准备：智能挑选本地玩家候选 + 校验表基址 + 可选应用行 |
| `inject-kit\apply-glow.ps1` | 全图一次性应用（不用常驻循环时的备用方案） |
| `inject-kit\tabedit.ps1` | 全局高亮表行读取 / 备份 / 改色 / 还原 |
| `inject-kit\readtab.ps1` | 读取表行的 13 个字段 |

### 历史遗留（早期方案，通常不需要）

| 脚本 | 说明 |
|---|---|
| `inject-kit\run-apex.ps1` | 早期启动脚本（overlay 时代） |
| `inject-kit\run-apex-kmap.ps1` | 早期 kdmapper 封装（渲染钩子时代） |
| `inject-kit\run-sc3.ps1` | 早期第三套启动方案 |
| `inject-kit\sign.ps1` | 早期驱动签名脚本（当前用 kdmapper，不需要签名） |
| `inject-kit\verify.ps1` | 早期基线校验（含 overlay、签名检查，已过时） |
| `inject-kit\quickcheck.ps1` | 早期基线采样 |

---

## 文档索引

| 文件 | 内容 | 最后更新 |
|---|---|---|
| [`Javelin-B方向-资料与问题清单.md`](Javelin-B方向-资料与问题清单.md) | 主体文档，186 节，全部偏移与证伪记录（含手雷系统第 177/186 节、架构改造第 185 节、血条调研第 178/183/184 节） | 12-02 |
| [`docs/GLOW-COMPLETE-GUIDE.md`](docs/GLOW-COMPLETE-GUIDE.md) | 高亮系统完整实现指南（含外观字段与行号映射） | 12-01 |
| [`docs/ROW-MAP.md`](docs/ROW-MAP.md) | **全局高亮行号映射表**（9 种类型 + 外观字段 + 配色方案 + 穿墙条件） | 12-01 |
| [`docs/uc-question-squad-ui.md`](docs/uc-question-squad-ui.md) | 小队面板/地图污染问题的英文问询稿 | 11-30 |
| [`docs/highlight_reference.md`](docs/highlight_reference.md) | UC 原文摘录 + **实测对照（含两处资料纠错）** | 11-30 |
| [`docs/archive/注入方案-Javelin环境.md`](docs/archive/注入方案-Javelin环境.md) | 早期进程内注入方案（历史） | 11-21 |
| [`docs/archive/APEX-近期反作弊分析-复现方案.md`](docs/archive/APEX-近期反作弊分析-复现方案.md) | 反作弊分析（历史） | 11-21 |
