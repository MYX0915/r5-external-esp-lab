# 训练场道具 / 枪架武器 位置读取可行性（2026-12-08 实测）

> 环境：r5apex_dx12 pid 21748，mdump 驱动已映射（只读 ro=1），
> 模块基址 0x7FF6575C0000，SizeOfImage 0xDFF3000。
> 硬件锚点全部来自 `modinfo` / `sc_loc.txt` / `sc_loot.txt` / 本次实读内存块。

## 1. 结论（一句话）

- **道具和枪架武器确实在 cl_entitylist 里**，用现有外部 RPM 就能枚举、能读到型号；
- **但 `m_vecAbsOrigin` 那条路在本构建是死的**：`+0x170 / +0x178 / +0x17C` 对道具全为 0，
  `+0x17C` 里放的是**角度**（90/180/270/360），不是坐标；
- 实体对象总长正好 **0x1610** 字节，里面**没有世界坐标、也没有坐标帧矩阵**（0x0~0x2000 全扫过）。
- 也就是说：**「枚举」已经通了，「定位」还没通**，缺的是道具的世界变换从哪来的。

## 2. 已实测通过的偏移（本构建）

| 字段 | 偏移 | 实测值 |
|---|---|---|
| EntityList（数组 RVA） | `module + 0x6B515D8` | 0x7FF65E1115D8，与偏移表 `[Mics] EntityList` 一致 |
| 高亮表 RVA | `module + 0x72BE6C0` | 0x7FF65E87E6C0，与 `highlightSetting` 一致 |
| 实体步长（句柄表） | 0x20 | 967 个非空句柄 |
| 实体对象大小 | **0x1610** | `ent+0x1610` 读到的是下一个实体的 vtable |
| `m_iSignifierName` | `+0x478`（char*） | "prop_survival" / "prop_loot_grabber" |
| `m_ModelName` | `+0x30`（char*） | `mdl/techart/mshop/weapons/class/pistol/p2020/p20…`、`mdl/props/death_box/death_box_01.rmdl` |
| `m_customScriptInt` | `+0x15D4` | 0x84 = 132 |
| `m_weaponNameIndex` | `+0x15E0` | u32=0x01FF0086（高 16 位 0x01FF，低 16 位 0x0086） |
| `m_survivalPropFadeDist` | `+0x15F4 / +0x15F8` | 4000.0 / 4000.0 |
| `m_localAngles` | `+0x390` | (317.99, 180, 270) ← 俯仰/偏航/翻滚，不是坐标 |

相机（本地实体 +0x1F78，**可用锚点**）：
`(-7127.62, -206.25, 42.05)`，视角 `+0x1F84 = (21.56, -179.64, -0.04)`。
玩家眼高 62 单位 ⇒ 地面 z ≈ -20，坐标量级说明 W2S 可以直接用。

## 3. 为什么 UC 那套 `+0x17C` 在本机构建不成立

| 实体 | +0x170 | +0x178 | +0x17C |
|---|---|---|---|
| prop_survival 0x1A0809CE0 | (0,0,0) | (0,0,317.99) | 0.0（u32=0x00001AA2） |
| prop_survival 0x1A080B2F0 | (0,0,0) | (0,0,0) | 0.0 |
| prop_loot_grabber ×15 | (0,0,0) | (0,0,0)~(0,0,1.5) | **90 / 180 / 270 / 360** ← 角度 |

驱动器侧 `loot` 命令扫描 200 个 prop_survival，`ok=0` 全灭 —— 与上表一致。
与主文档第 99.2 / 105.4 / 107.4 节的旧结论完全吻合（loot 坐标不在实体头部）。

## 4. 顺手发现的两个环境问题（会卡住后续所有实验）

1. **偏移表里玩家侧全局是旧构建的值**
   - `LocalPlayer = 0x3EAC668` 读出 `0x100002002`（不是指针）
   - `localplayerHandle = 0x3D3A8D0` 读出 0
   - ⇒ 驱动 `findlocal` 恒返回 `slots=0 candidates=0`，`nearall / weaponprobe / findweapon`
     这类依赖 `g_localIdx` 的命令全部失效。
   - 但 `EntityList / highlightSetting / DT_* 字段偏移` 都是对的 ⇒ **同一份偏移表里混了不同构建的段**。

2. **内存里的驱动不是现在这份 mdump.c**
   - `rdm` 回包格式与源码 MultiRead 不一致（旧版按 8 字节/条回，新版是 `RD01 + n + [len][data]`）；
   - `dumpblk` 命令不通（请求被当成 rdm 处理）；
   - 结论：要加新命令 / 修 loot 过滤，必须 **升 gen（当前 35 → 36）重新映射，而驱动不能热卸载，得重启系统**。

## 5. 本机可用的快速通道（重要）

`rdm` **多段**语法可用（一次最多 128 段），实测：

```
rdm 5 0xADDR1 32 0xADDR2 32 ...          # sc_rd.bin = RD01 + n + [len][data]*
```

⇒ 一次往返可以抓几十个实体的数据，967 个句柄全量分类只要 ~10 次往返。
本轮脚本就是按这个写的。

## 6. 新增脚本

| 文件 | 作用 |
|---|---|
| `inject-kit/probe_loot.py` | EntityList 全量枚举 → sig/model 分类 → 原点候选 + Arsenal 控制台字段 → `loot_probe.csv` |
| `inject-kit/claims_check.py` | 逐条核对 UC 帖子里的偏移（0x170/0x178/0x17C/0x30/0x16A4…） |
| `inject-kit/prop_pos_probe.py` | 驱动 rdm 的最小封装（多段、重试、`RD01` 解析） |
| `inject-kit/find_cframe.py` | 在实体内存里找 3×4 坐标帧矩阵（正交 + 大平移） |
| `inject-kit/chase_ptr.py` | 沿实体内部指针下钻一层找坐标帧（通道空闲时跑） |
| `inject-kit/entity_pool_scan.py` | 按 0x1610 步长走实体池、按 sig 指针分组 |
| `inject-kit/chase2.py` | 修好批量解析后的两层下钻（等长段 + 试探还原边界） |
| `inject-kit/chase3.py` | 检测器自检 + 整对象 0x1610 指针扩散 |
| `inject-kit/find_frame2.py` | 三种矩阵布局（列4平移 / 3×3+平移 / 4×4）的帧检测 |
| `inject-kit/ptr_map.py` | 把实体内部每个指针的目标块判读成「字符串 / vtable / 坐标 / cframe」 |
| `inject-kit/scan_ref_regions.py` | scanptr 命中区里找实体指针数组与变换数组 |
| `inject-kit/scan_quantized.py` | int32/int16 定点、半精度形态扫描 |

冒烟结果（前 260 个句柄）：命中 15 个 `prop_loot_grabber`（death_box 模型），
三个原点候选全部无效 ⇒ 探针链路本身是通的，坏的是「坐标字段」这个假设。

## 6.5 第二轮：反向引用 + 两层指针下钻（2026-12-08 01:1x 实测）

### 6.5.1 先修了一处脚本级 bug（很重要）

驱动 `MultiRead` 对**读失败的段只写 len、不写 body**（源码里 `len` 是请求长度，`got` 才追加数据）。
所以批量多段解析不能按「len 定长」硬切，否则一个失败段会让**整批错位**。
`chase2.py` 里的 `parse_uniform()` 用「下一段的 len 是否等于本段请求长度」来试探还原边界，
修完之后 64 段 / 96 段的批量读稳定可用。

### 6.5.2 `scanptr` 反向引用结果（道具 0x1A0809CE0）

命中集中在 3 个低地址区：

| 区域 | 命中点数 | 性质 |
|---|---|---|
| 0x10DB0000 | ≥2（0x10DB0E68 / 0x10DB22A8） | 密集实体指针数组（8 字节步长） |
| 0x12190000 | ≥2（0x121976C0 / 0x12197BE0） | 同上 |
| 0x124E0000 | 1（0x124ED8E0） | 同上 |

⇒ 这三处是「持有实体指针的列表」（可见列表 / 场景列表 / 链接页），
但**列表里没有紧随其后的变换矩阵**：对三个区域各 dump 0x20000 后，
`3×4 cframe / 3×3+平移 / 4×4 平移` 三种布局命中 **0 个**。

### 6.5.3 整对象指针扩散（0x1610 全字节）

| 目标 | 内部指针 | 下钻目标块 | 带世界平移的 cframe |
|---|---|---|---|
| 0x1A0809CE0（P2020 枪架武器） | 71 | 71 × 0x300 | 0 |
| 0x1A080B2F0（弹药） | 69 | 69 × 0x300 | 0 |

指针目标逐个判读后分布是：vtable 族（0x7FF65A72xxxx）、模型名字符串、
`_1801_cl_entityScriptId` 一类的脚本 ID 表、以及 0xB28~0xC98 一串**自指指针**
（`ent+0xB28/0xB48/0xB80…-> 0x1A0809CE0`，即 DT_EntityLinkPage 的嵌入式链表节点）。
没有一处带世界坐标。

### 6.5.4 顺带拿到的重要副产品：能认出「哪个是枪架武器」

`m_ModelName(+0x30)` 直接把两类道具分开了：

```
0x1A0809CE0  mdl/techart/mshop/weapons/class/pistol/p2020/p20…   ← 枪架上的 P2020
0x1A080B2F0  mdl/weapons_r5/loot/_master/w_loot_wep_ammo_sc.r…   ← 地上的弹药拾取
```

⇒ **「枪架上是什么枪」已经能读出来**（型号 + `m_customScriptInt` + scriptId），
只差「那把枪摆在哪」这一个量。

### 6.5.5 本轮结论

- 道具实体本身（0x1610 全字节）+ 一层指针目标，都**不含世界变换**；
- 反向引用命中的持有者只有**指针数组**，没有并行矩阵数组；
- 变换来源只剩两类可能：
  1. **渲染侧 per-frame model instance**（GPU/场景侧，按句柄 keyed，需要从 `ent+0xFD0` 的 studioHdr 链或渲染器遍历函数反推）；
  2. **空间网格 cell**（`m_cellX/Y/Z` + 局部偏移；本构建里 `+0x0/+0x8/+0x10/+0x18` 是 vtable/指针，
     说明这 4 个字段的偏移是「相对类数据块」而非绝对，需要先解出基址）。

### 6.5.6 追加实验（同轮，全部为负结果）

| 实验 | 命令/脚本 | 结果 |
|---|---|---|
| 0xFD0（studioHdr 链）等 10 条支线两跳下钻 | `chase_branch.py` | 433 个二跳指针，只有 1 个共享目标 0x439EFE80 命中"帧"，复核为**假阳性**（同一三元组循环右移） |
| 全局上下文 0x439EFE80 区域 0x20000 | `find_instance_list.py` | 226 个"帧"候选，**全是排列/常量造成的假阳性**；离相机 800 内 0 个 |
| 0xB0 步长记录解析 | `gctx_records.py` | 记录里平移全是 0 或排列错位值，**不是实例表** |
| 全堆相机坐标搜索 | 驱动 `hv -7164.14 -220.48 42.03 2` | `hv done hits=128`，命中地址 0xACC2C0 级别（模块/常量区），且 `hv` 的日志格式串 `%d` 未被内核 printf 支持，参数没打出来 |

⇒ **cframe 检测器本身是"过拟合"的**：对随机字节也容易凑出"正交 + 大平移"，
所以上面这些命中都不能当证据。可靠判据必须是「同一步长连续 N 条 + 平移各不相同 + 与已知实体空间关系自洽」。

### 6.5.7 本轮真正的判定

```
道具世界变换   ✗ 不在实体对象内（0x1610 全字节）
               ✗ 不在实体一层指针目标（71 × 0x300）
               ✗ 不在实体二跳（433 个目标）
               ✗ 不在 scanptr 找到的三个持有者数组里
               ⇒ 只能来自「渲染侧 per-frame 实例表」或「空间网格 cell」，两者都需要新的切入手段
```

## 7. 下一步（按性价比排序）

### 7.0 本轮已排除（不用再试）

```
✗ ent+0x170 / 0x178 / 0x17C（含 UC 的 m_vecAbsOrigin）     道具全 0
✗ 实体 0x1610 全字节的 float / int32 定点 / int16 定点扫描  无地图量级坐标
✗ 实体内部 71 个指针 × 0x300 一层下钻                       无 cframe
✗ scanptr 三个命中区各 0x20000                             无 cframe，只有指针数组
✗ DT_BaseEntity 的 m_cellX/Y/Z + m_localOrigin（0x0/8/10/18） 与 vtable 冲突，是相对偏移不是绝对
```

### 7.1 推荐顺序（已按本轮结果改写）

```
① 判据先立起来（否则继续白跑）
   写 cframe_run_scan：要求「同一步长 stride 连续 N≥8 条 + 每条平移互不相同 +
   平移量都在同一片地图区域」→ 只认这种「矩阵数组」，单位矩阵式的孤立命中一律丢掉。
   这条判据必须先在已知样本上自检（目前连相机帧都找不到，说明 Apex 客户端根本不是
   把相机存成 cframe，而是 origin + angles 两个字段 ⇒ 道具也大概率是同构：
   「vec3 位置 + vec3 角度」，那么要找的是 vec3，不是矩阵）。

② 换假设：先找「同一实体的两个 vec3 副本」
   玩家身上已知：+0x1F78 = camera_origin（vec3，Angles 在 +0x1F84）。
   道具缺的极可能就是一个同构的 vec3 字段，只是 Offset 不同、或位于子对象里。
   做法：把道具整对象按 0x1610 切两半，在 0x800~0x1610 里对每个 4 字节偏移 t
   求「t 处 vec3」与「t+0x18 处 vec3」的差值分布；命中特征是差值为小整数或全 0 副本。

③ 驱动 gen36 加两条命令（需重启，一次做完）
   · loot 过滤加 weaponx / prop_arsenal，同时输出 +0x30 模型名与 Arsenal 的
     m_consolePos0(+0x1610) / m_consolePos1(+0x161C)；
   · vecscan <x> <y> <z> <r> <stride>：沿 stride 步长在堆里找「vec3 数组」，
     输出命中基址 + 条数 + 首条平移 —— 比现在的 hv 有用（hv 的日志 printf 已坏，
     %d 没被内核格式化，参数全丢）。

④ 渲染器侧反推（真正的根路线，成本最高）
   用 .text 里读 +0x30（m_ModelName）或 +0x478（m_iSignifierName）的代码反查调用者，
   找到「生成实例变换」的那条路径；仓库里 tools/ 已有 capstone 反汇编与 xref 脚本。
```

### 7.2 顺便要修的两个小东西

```
· hv 的日志格式串：KF("[mdump] hv start (%d,%d,%d) r=%d [x100]") 内核 printf 不支持 %d，
  实际输出成字面量，排查时看不到参数。改成 ×100 的整数 + %ld。
· sc_loot.txt 的 pos=(%d,%d,%d) 同样是格式串问题，posOk 之外的值一律没打出来。
```

