# 任务简报：读取本地测试实例内存，定位物资实体坐标

> 这是一个**本地私有测试环境**里的内存结构分析任务。目标是搞清楚「拾取物实体在世界里的位置存在哪」，
> 用于本地离线可视化实验。

## 0. 环境

| 项 | 值 |
|---|---|
| OS | Windows 10/11 x64 |
| 目标进程 | `r5apex_dx12.exe`（Apex Legends，**本地测试实例**，构建号 26772072） |
| 模块基址 | 每次启动都变，从下文「§2 取基址」获得（示例 `0x7FF794C60000`） |
| 工作目录 | `E:\Users\MYX\Desktop\test-game` |

## 1. 内存访问方式（已就绪，不需要你自己实现）

本机已经有一个**常驻的内存读写代理**，对外只暴露一个**文件协议**。
你不需要知道它内部怎么实现，也不需要驱动/句柄/注入——只要按下面格式收发文件即可。

### 1.1 下发请求

```
1) 把命令文本写到 C:\ProgramData\sc_req.tmp
2) 用「原子替换」把它移动成 C:\ProgramData\sc_req.txt
   Windows API: MoveFileEx(src, dst, MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH)
   Python:      os.replace(tmp, req)        ← 注意是 replace，不是普通写
3) 命令以 \r\n 结尾
```

> 普通 `open(req,'w')` 会被代理判为不完整，务必用「写 tmp + 原子替换」。

### 1.2 读结果

读内存命令的结果写到 **`C:\ProgramData\sc_rd.bin`**，格式：

```
偏移 0x00  char[4]  magic = "RD01"
偏移 0x04  u32      段数 n
之后按段循环：
           u32      len
           u8[len]  data
```

⚠️ **重要**：某一地址读失败时，段头里的 `len` 仍是**请求长度**，但后面**不跟数据**。
所以：
- 优先用「单段」读（`n=1`），不会错位；
- 必须批量时，**所有段用同一长度**，解析时用「下一个 4 字节是否等于该长度」来试探还原边界。

### 1.3 命令

```
rdm <n> <0xADDR> <LEN> [<0xADDR> <LEN> ...]    读内存（n ≤ 128，单段上限 0x200000）
p 0x<ADDR>                                     探针：首 8 字节打到 C:\ProgramData\kmaplog.txt
modinfo                                        写模块基址/镜像大小到 C:\ProgramData\sc_modinfo.txt
```

最小示例（读 16 字节）：

```
请求: rdm 1 0x199375E10 16
结果: RD01 | n=1 | len=16 | <16 bytes>
```

Python 参考实现（可直接复制）：

```python
import os, struct, time

RD, REQ, TMP = r'C:\ProgramData\sc_rd.bin', r'C:\ProgramData\sc_req.txt', r'C:\ProgramData\sc_req.tmp'

def read_mem(addr, size, tries=8):
    cmd = f'rdm 1 0x{addr:X} {size}\r\n'
    for _ in range(tries):
        t0 = os.path.getmtime(RD) if os.path.exists(RD) else 0
        try:
            open(TMP, 'w').write(cmd)
            os.replace(TMP, REQ)
        except OSError:
            time.sleep(0.15); continue
        for _ in range(60):
            time.sleep(0.06)
            if not os.path.exists(RD) or os.path.getmtime(RD) == t0:
                continue
            b = open(RD, 'rb').read()
            if len(b) >= 12 and b[:4] == b'RD01':
                n, ln = struct.unpack_from('<II', b, 4)
                if n == 1 and ln == size and len(b) >= 12 + size:
                    return b[12:12 + size]
        time.sleep(0.2)
    return None
```

## 2. 取模块基址

两种方式，任选：

1. 读日志 `C:\ProgramData\kmaplog.txt`，找最近一行 `feed scan mb=0x... ` —— `mb` 就是基址；
2. 直接看 `C:\ProgramData\sc_modinfo.txt` 的 `base`（如果它和日志不一致，**以日志为准**）。

## 3. 已确认的偏移（构建 26772072，本机实测）

### 3.1 全局（相对模块基址）

```
EntityList          +0x6B53758     实体表数组本体就在这个地址（不是指针的指针）
LocalPlayer         +0x3EAE768     存的是本地实体指针
highlightSetting    +0x72C0840
```

### 3.2 实体（相对实体指针）

```
+0x000  vtable
+0x030  m_ModelName        char*   （例如 mdl/.../p2020/...）
+0x170  m_vecAbsOrigin     对道具恒为 0，不要用
+0x18C  m_shieldHealth     u32
+0x190  m_shieldHealthMax  u32
+0x330  m_iHealth          u32
+0x340  m_iTeamNum         u32
+0x390  m_localAngles      vec3（角度，不是坐标）
+0x478  m_iSignifierName   char*  （"prop_survival" / "prop_arsenal" / "weaponx" …）
+0x481  m_iName            内联 ASCII
+0x590  m_scriptName       内联 ASCII
+0x698  m_lifeState        u8（0 = 存活）
+0x978  m_animRelativeData
+0x1F78 camera_origin      vec3  ← 本地实体的相机世界坐标（已验证可用）
+0x1F84 m_viewangle        vec3
+0x7830 （真人玩家）世界坐标 vec3
```

### 3.3 拾取物特有（`prop_survival`，对象总长 **0x1610** 字节）

```
+0x15D0  m_ammoInClip
+0x15D4  m_customScriptInt   u16/u32，取值落在 1..416（物品 ID 域）
+0x15D8  m_survivalProperty
+0x15E0  m_weaponNameIndex
+0x15F4  m_survivalPropFadeDist  float（实测 4000.0）
```

### 3.4 实体表项

```
stride 0x20：
  +0x00  u64 entity_ptr
  +0x08  u32 serial
```

## 4. 任务

### 4.0 现场状态（2026-12-08 17:0x 实测）

```
关卡           mb + 0x365A514 内联字符串 = "mp_rr_canyonlands_staging_mu1"（训练场，已确认）
本地玩家        hp(0x330)=100 team(0x340)=4 name=player
脚 0x376C      (-11740.00, 476.00, 1577.05)
相机 0x1F78    (-11739.88, 476.00, 1639.05)     差 62 单位 = 眼高，偏移自洽
实体表         前 0x8000 字节扫出 250 个非空实体
  signifier:   prop_survival×6  prop_dynamic×4  prop_loot_grabber×15
               zipline×20  zipline_end×22  prop_door×9  player×1  worldspawn×1
  m_scriptName: vending_machine×15  jump_tower×2  skydive_tower×2  arsenal×1  ...
```

### 4.0.1 ⚠ 关键未决问题：活体坐标疑似带「realm 偏移」

静态标记的范围是 `X∈[-9428, 2742]  Y∈[-4117, 6254]  Z∈[-210, 3218]`，
而本地玩家活体坐标 `X=-11740` **落在静态范围之外约 2300 单位**。
训练场是按玩家实例化的（脚本里有 `GetCombatRangeRealm`），很可能每个实例有一份**全局平移**。

⇒ 所以「活体坐标 ≈ 静态坐标」这个假设**不成立**，必须先把偏移解出来：

```
对每个实体 e、每个候选偏移 o 处的三元组 v(e,o)：
    d(e,o) = v(e,o) - nearest_static_marker(v(e,o))
若存在某个 o，使得同一类的多个实体给出的 d 向量**彼此一致**（阈值 1~5 单位），
则该 o 就是坐标偏移，那个 d 就是 realm 偏移。
```

这条判据比「和静态坐标直接比距离」强得多——它不需要事先知道实体和标记的对应关系。

### 4.1 目的

判断「拾取物实体的世界坐标」到底是否存在于实体对象内。
**已知结论（待复核）**：实体 0x1610 字节内没有任何世界坐标，也没有 3×4 变换矩阵。

### 4.2 方法（关键：用静态标记当 ground truth）

本机有一份**地图静态刷点表**（从关卡实体数据导出，两份独立来源交叉核对过，偏差 0.006 单位）：

```
E:\Users\MYX\Desktop\test-game\artifacts\retail-map\training-supplies-coordinates.json
  point_markers[]  81 个点标记   {marker, position:[x,y,z]}
  regions[]        51 个区域     {marker, start:[x,y,z], end:[x,y,z]}
  合计 183 个参考点，地图 mp_rr_canyonlands_staging_mu1（训练场）
```

步骤：

1. 用 §2 取基址；读 `mb + 0x3EAE768` 得本地实体指针，再读 `+0x1F78` 得相机坐标，作为坐标系校验
   （靶场地面 z ≈ -18，相机 z ≈ 42）。
2. 枚举 `mb + 0x6B53758`，每 0x20 取一个实体指针（跳过 0 / 非法值）。
3. 对每个实体读头部 0x480，取 `+0x478` 签名串与 `+0x30` 模型串，做分类统计。
4. **重点**：对所有 `prop_survival` / `prop_arsenal` / `weaponx` 以及模型名含 weapon/loot/ammo 的实体，
   读满 **0x1610** 字节，然后**逐 4 字节偏移**取 float 三元组，
   判断它是否落在某个静态标记的 ±60 单位内。
5. 输出：

```
实体地址 | 索引 | 签名 | 模型 | 命中偏移 | 该偏移的三元组 | 最接近的标记名 | 距离
```

以及汇总结论：**命中 / 未命中**，命中则给出「坐标在实体内的偏移」。

### 4.3 期望产出

- `live_vs_static.csv`：逐条对照
- 一句话结论：道具坐标字段是否存在（存在则给偏移，不存在则说明已排除的范围）
- 如果未命中，请同时报告「实体里出现过的所有疑似坐标偏移」（|x|>300 的三元组及其偏移），并标注它们与静态标记的最近距离

## 5. 已知坑（省你时间）

1. `m_vecAbsOrigin (+0x170)` 对本类实体恒为 0；`+0x178/+0x17C` 也无效，`+0x17C` 里是角度。
2. 实体对象长度正好 0x1610，`+0x1610` 读到的是**下一个实体**的 vtable。
3. `m_customScriptInt (+0x15D4)` 实测在 1..416 范围，可作物品 ID；但**它不带位置信息**。
4. 单段读最稳；批量读必须等长段，否则一个失败段会让整批错位。
5. 只读，不要写内存；本任务不需要任何写入。
