import io

base = r"E:\Users\MYX\Desktop\test-game"

add = """

---

## 十五、实战验证：arena 槽指针存在，但虚拟路径读不到（2026-12-11 22:4x）

### 15.1 决定性证据：0x30000 关系成立

对**本地玩家**读数（`kmaplog` 的 `local=0x19A2DD870`）：

```
*(lp+0x170) = 0x1E1B80002D64
*(lp+0x178) = 0x1E1B80032D64
差值        = 0x30000          <- 正好等于 16384 x 12
```

这与 KDU 项目记录的「两块 arena 相距 0x30000 = 16384×12 字节」**完全一致**，
可以确认这版 build 里**确实存在同一个 arena 结构**，`+0x170 / +0x178` 是两个引用。

### 15.2 但这两页在虚拟路径下读不到

对照实验（同一时刻、同一驱动）：

```
模块基址      0x7FF678700000    OK    4D 5A 90 00
本地玩家结构  0x19A2DD870       OK    50 11 7C 7B ...
arena 指针    0x1E1B80002D64    FAIL
arena 页基址  0x1E1B80002000    FAIL
arena 页基址2 0x1E1B80032000    FAIL
```

指针三次读取完全一致（不是随机垃圾），所以**指针是真的，只是那两页
`MmCopyVirtualMemory` 看不见**——这正是 KDU 要另开一条「自走页表 + 物理读」
路径的原因（他们的 OP_READ / OP_PREAD 双路径）。

### 15.3 本项目的驱动已经补上这条路径

`test/mdump.c` 新增（约 150 行）：

```
ResolveMmCopyMemory()   动态解析 MmCopyMemory（名字拆两段拼，避免明文）
TargetDtb(proc)         EPROCESS + 0x28 取 DirectoryTableBase，换进程自动失效
VaToPa()                四级步进，支持 1GB / 2MB 大页
MemReadPhys()           跨 4KB 页逐页翻译后物理读
MemRead()               虚拟路径失败时自动兜底走物理路径
```

也就是说：**overlay 和所有探针不需要改一行**，读不到的页会自动走物理路径。

驱动代号提到 `BUILD_GEN 37`，产物 `bin\\mdump.sys`（145,920 字节，22:45）。

### 15.4 为什么这次没能立刻验证

```
provider 2 (Gdrv)   Error writting kernel memory, abort   <- 上次成功，这次失败
provider 0 (NalDrv) 0xC000009A (STATUS_INSUFFICIENT_RESOURCES)
```

旧实例 gen36 仍在运行（`feed scan` / `esp tick` 正常），很可能是重复映射冲突。
按项目自己的规矩：**映射要游戏未运行时做**，而且先把旧实例重启掉更干净。

### 15.5 下次的验证步骤

```
1) 完全关闭 Apex（驱动实例随重启消失）
2) 管理员运行 inject-kit\\bin\\map-driver.cmd   （provider 2 优先）
3) 确认 kmaplog 出现 gen=37
4) 启动 Apex 进对局
5) python inject-kit\\kdu_arena_check.py
   期望：arena 指针那两行从 FAIL 变成 OK，并给出坐标
6) 若读到坐标，再量它的更新频率：
      高于 +0x978  -> KDU 的 arena 方案成立，坐标跟随问题解决
      与 +0x978 相当 -> arena 是低频快照，仍需外推
```
"""

with io.open(base + r"\\上下文衔接.md", "a", encoding="utf-8") as f:
    f.write(add)
print("doc ok")
