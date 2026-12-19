import io

base = r"E:\Users\MYX\Desktop\test-game"
doc = base + r"\上下文衔接.md"

add = """

---

## 十八、Shadow CR3（EAC CR3 Shuffle）实测排除（2026-12-18）

### 18.1 社区假设

UC 观点：EAC 维护**影子 PML4**，`EPROCESS.DirectoryTableBase` 指向一份延迟同步的
克隆页表，外部读取拿到的都是 stale 内存副本，高频轮询无效。

本轮实验的目标是判定：**当前读取通路是否存在页表级 stale**。

### 18.2 两条读取通路（必须分清）

| 通路 | 实现 | 使用的 DTB 来源 |
|---|---|---|
| 业务主线 | `MemRead → MmCopyVirtualMemory` | 内核内部 `KeStackAttachProcess` |
| 诊断（dtbcheck 用） | `*(EPROCESS+0x28)` → 手动 PML4 walk → 物理读 | 静态 DTB |

⚠️ **重要**：`MmCopyVirtualMemory` 内部 attach 到目标进程时用的**也是 EPROCESS 里那个
DTB**，和手动 walk 同源。所以 `dtbcheck` 的 `A == B` 是**必然结果**，
它只能证明「手动页表步进实现正确」，**不能**作为「无影子 CR3」的判据。

### 18.3 真正有判别力的证据

**影子页表的粒度是 PTE / 4KB 页映射**，它不可能做到「同一页表空间里一部分字段
实时刷新、另一部分冻结」。

同一时刻同一进程的实测：

| 字段 | 35Hz 采样 3 秒内变化次数 | 说明 |
|---|---|---|
| `*(ent+0xF88)+0xA0`（渲染矩阵，玩家） | **102~106** | 逐帧写入，实时 |
| `*(ent+0xF88)+0x5F0`（渲染矩阵，假人） | 持续变化 | 同上 |
| `ent+0x7830`（origin） | **0** | 引擎 ~4Hz 网络快照写入 |

→ 同一地址空间下部分字段 live、部分静止 ⇒ **不存在页表级 stale**

### 18.4 dtbcheck 实测（gen47）

命令：`dtbcheck <hexVa> [ms]`（默认 5000，范围 200~60000）

输出统计行：
```
[dtbstat] ms=<采样时长> samples=<次数> mismatch=<A!=B 次数>
          a_chg=<A 变化次数> b_chg=<B 变化次数>
          a_fail=<A 读失败次数> b_fail=<B 读失败次数>
```

**测试 1 — 本地玩家相机（持续变化），10 秒**

```
[dtbstat] ms=9950 samples=200 mismatch=0 a_chg=174 b_chg=174 a_fail=0 b_fail=0
RESULT: A==B across samples, both saw changes
```

**测试 2 — 移动中的假人渲染矩阵（重负载），10 秒**

```
[dtbstat] ms=9950 samples=200 mismatch=0 a_chg=179 b_chg=179 a_fail=0 b_fail=0
RESULT: A==B across samples, both saw changes
```

**测试 3 — 同 4KB 页相邻 VA 对照**

```
[dtbcheck] neighbor +0x8   identical=1
[dtbcheck] neighbor +0x40  identical=1
[dtbcheck] neighbor +0x100 identical=1
```

**对照 — 静止的 origin 地址**

```
[dtbstat] ms=9950 samples=200 mismatch=0 a_chg=0 b_chg=0 a_fail=0 b_fail=0
（值本来就静止，符合引擎低频写入）
```

### 18.5 附带发现：DTB 低 12 位是 PCID 标志

```
dtb = 0x42967F002      <- 低 12 位 = 0x002
```

x64 的 CR3 低 12 位存 PCID/标志位，**手动 walk 前必须 `& ~0xFFF`**。
已确认 `VaToPa()` 里用的是 `table = dtb & PTE_PFN_MASK`（0x000FFFFFFFFFF000），
mask 正确。换机器/换 Windows 版本时要留意这一点。

### 18.6 结论

1. **当前读取通路（MmCopyVirtualMemory）不存在页表级 stale**；
2. **`A==B` 不是判据**（同源必然相等）；判据是「同页表下部分字段 live、部分静止」；
3. 观测到的 ~200ms 滞后来自**引擎侧低频写入**（origin 是 ~4Hz 网络快照），
   不是页表层，也不是 CR3 shuffle；
4. 消除滞后的正确方向是**读 RenderProxy 渲染矩阵**（逐帧数据），
   而不是去捕获线程 runtime CR3；
5. 已补齐三条闭合测试：10 秒连续采样计数、同页相邻 VA 对照、重负载（移动实体）复测。
"""

with io.open(doc, "a", encoding="utf-8") as f:
    f.write(add)
print("doc section 18 written")
