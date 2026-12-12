import io

base = r"E:\Users\MYX\Desktop\test-game"
doc = base + r"\上下文衔接.md"

add = """

---

## 十六、2026-12-12 实战可用：IOCTL 通道 + 渲染矩阵坐标 + 实时 FOV

这一天的目标是把「框跟不上人」彻底解决，最后达成了。核心是三个独立的坑，
按发现顺序记录。

### 16.1 蓝屏取证与根因（0x1E）

一天内四次蓝屏，用 `C:\\Windows\\Minidump` + 事件日志（ID 1001）取证：

```
12-12 00:27:43  0x1E 0xC0000005 @0xfffff804f0598824   ← 我们的 MdDevCreate
12-12 00:34:58  0x1A 0x3F                             ← 驱动未加载仍复现
12-12 00:41:54  0x1A 0x3F                             ← 同上
12-05 22:59:17  0x1A 0x4477                           ← 项目开始前就有
```

- **0x1E 是我们的**：`IoCreateDeviceSecure` 原型漏了 `BOOLEAN Exclusive`，
  参数整体错位，进 ntoskrnl 后访问违例（kmaplog 停在 entry 后第一行可佐证）。
- **0x1A 不是我们的**：驱动未加载时仍以约 7 分钟间隔复现，且 12-05 已有先例。
  嫌疑：第三方内核驱动（`nfwfp` 雷神 WFP / `JSBWYProcess`）或内存硬件。

### 16.2 为什么 KDU 能建设备、我们的不行

KDU 的 `-scv` 说明里写着「`-drvn` 只对 shellcode 版本 3 有效」：

| 版本 | 行为 |
|---|---|
| v1（默认，我们一直用的） | 只铺镜像 + 调入口点，**不构造 DRIVER_OBJECT** |
| v3 | `DriverExtension = driverObject+1`、Type/Size/Flags/MajorFunction[] 全填、`ObInsertObject` 注册 |

`IoCreateDevice` 第一步读 `DriverObject->DriverExtension`（偏移 **+0x30**），
v1 下为空 → 读 0x30 处地址 → 0x1E。蓝屏 param4 = 0x30 正是这个偏移。

**正确映射命令**：

```
kdu.exe -prv 2 -scv 3 -drvn mdumpNN -map mdump.sys
```

### 16.3 IOCTL 通道（往返 8~16ms -> 0.0085ms）

文件轮询通道（写 `sc_req.tmp` / MoveFileEx / 驱动每 8ms 轮询）单次往返 8~16ms，
这是「框总慢 1~2 帧」的物理下限。改成 DeviceIoControl 后：

```
中位 0.0085 ms   p90 0.0102 ms   max 0.0524 ms
```

协议（METHOD_BUFFERED，输入输出共用 SystemBuffer）：

```c
in : { Magic='MDIO', Count, Len[64], Addr[64] }
out: { Magic, Count, Got[64] } 紧跟各段数据
IOCTL = CTL_CODE(FILE_DEVICE_UNKNOWN, 0x811, METHOD_BUFFERED, FILE_ANY_ACCESS)
```

配套必须注意的四件事（都踩过）：

1. **设备名/驱动对象名要带代号**（`\\Device\\mdumpctlNN`、`-drvn mdumpNN`）：
   手工映射的驱动卸载不掉，固定名第二次映射会 `0xC0000035` 名字冲突。
2. **所有权判定要「谁 gen 大谁做主」**，不能用「必须完全相等」：
   旧实例的线程可能在新实例 DeclareGen 之后又写回旧值，把新实例误杀。
3. **`current` 段可能被退出中的旧实例删掉**（读出来 magic=0），
   overlay 要有「扫 v30..v60 找有效段」的兜底。
4. **IOCTL 出缓冲要够大**：骨骼扫描块 `BONE_CHUNK = 0x40000`，若出缓冲也是
   0x40000，加上坐标读取就超 → 每次 IOCTL 失败 → 静默退回慢的文件通道，
   表现为「越打越慢、命中率只有 30%」。改成 0x100000 并按**数据量**分片。

### 16.4 坐标改成渲染矩阵（KDU 的做法）

实测（35Hz 采样、3 秒窗口）：

```
*(ent+0xF88)+0xA0   3x4 矩阵平移   变化 102/106 次 = 34Hz   3 秒移动 815 单位(≈7m/s)
ent+0x7830          我们原来用的      变化 0 次 = 0Hz
```

`+0x7830` / `+0x978` 是低频副本（几秒才写一次），所以框会画在空地上。
渲染矩阵才是每帧更新的真值。

实现照 KDU——**每实体固定一个槽，不搞每帧比较**：

```
实体首次出现：9 个候选槽各读一次
   候选 = 0xA0 0x140 0x190 0x1E0 0x230 0x320 0x370 0x3C0 0x5F0
   选「离 shm 身体坐标最近」的那个固定
之后每轮：*(ent+0xF88) + 该槽 读 48 字节 -> 平移 {m[3], m[7], m[11]}
```

两个必须做对的细节：

1. **所有状态按 `Inst` 键控，不能按数组下标**——驱动的实体列表每轮顺序会变，
   按下标存会导致状态错位、反复重置（实测命中率只有 33%）。
2. **锚点按「实体 × 槽」分开记**——`0xA0` 与 `0x5F0` 的原点高度差 40~50 单位，
   共用一份锚点时一切槽 Z 就跳，框会掉到地面。
3. rm 表要按 lastTick 回收，避免一局内实体不断刷新把表占满。

修完后 `rm = 412 / miss = 0`，命中率 100%。

### 16.5 实时 FOV（开镜时框会相对缩小）

W2S 原来用固定 FOV（`g_fovH = 106.1`），但游戏的渲染 FOV 随瞄具倍率变化。

定位（受控 A/B：同一视角，只切换开镜）：

```
*(base + 0x5269E40) = CViewSetup 对象，+0xE0 起是相机坐标/角度
  +0xD0 = tan(FOV_h/2)
      不开镜 1.3333 = tan(106.3/2)   与拟合值吻合
      开镜   0.9395 = tan( 86.4/2)   约 1.42 倍镜
  +0xD4 同比例（0.9336 -> 0.6579）
```

实现：

- 每 20 tick 刷新 CViewSetup 指针（模块基址从 kmaplog 的 `mb=0x` 行解析，
  因为 shm 头里没有 base 字段，暂不改驱动 ABI）
- tanH 并进主批次，**每轮（约 15ms）读一次**——0.3s 一次的初版在开镜过渡
  那 0.2~0.3 秒里会跳变
- 投影优先用实时 tanH（3s 有效），无效退回固定 FOV
- diag 日志带 `tanH=` 字段便于核对

### 16.6 当前可用状态

```
驱动   gen45, scv3, 设备 \\Device\\mdumpctl45
       映射命令 kdu.exe -prv 2 -scv 3 -drvn mdump45 -map mdump.sys
       （必须游戏关闭时映射；改名可绕过 NAME_COLLISION）
overlay bin\\ovl.exe
       IOCTL 优先（0.0085ms），失败退回 1ms 轮询文件通道
       坐标 = 渲染矩阵（每实体固定槽）+ 锚点校准
       投影 = 实时 tan(FOV/2)
实测   框全程贴人、开镜/关镜平滑跟随、无视距变化
遗留   开镜过渡期间的相机前移仍靠 shm 的 1~4Hz 相机坐标；
       若要更准，可把相机坐标也改成每轮从 CViewSetup +0xE0 读
```
"""

with io.open(doc, "a", encoding="utf-8") as f:
    f.write(add)
print("doc updated")
