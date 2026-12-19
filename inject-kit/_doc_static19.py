import io

doc = r"E:\Users\MYX\Desktop\test-game\上下文衔接.md"

add = """

---

## 十九、静态分析：重新 dump + 找 0xF88 引用（2026-12-19）

### 19.1 为什么之前做不了

11-24 那批静态分析（`analysis/sa_*.json`）依赖两个大 dump：
`C:\\ProgramData\\scdump\\69_7FF689681000.bin`（.text）、`76_...bin`（.rdata）。
重启后 `scdump` 下只剩 12288 个 1MB 碎片，**大 dump 没了**，脚本跑不了。
而且那批分析的题目是 Highlight/Glow 全局结构 `0x72BE6C0`（条目步长 0x34），
**和 `0xF88` / 实体结构无关**。

### 19.2 重新 dump（2026-12-19，gen47）

先看驱动有哪些读命令：`dumpblk` 一次只输出 4KB 文本（输出缓冲 0x10000 被文本撑爆），
**太慢**（.text 45MB 要 1 万次）。

改用 **`rdm` 批量读**（二进制，1MB 单段只要 0.04s）：

```
.text   VA=0x1000       size=0x2CA336C  -> analysis\\text_1000.bin      46805868 字节 (1.2s)
.rdata  VA=0x2CA5000    size=0x6A8162   -> analysis\\rdata_2CA5000.bin   6979936 字节 (0.6s)
.pdata  VA=0xDE72000    size=0xE4648    -> analysis\\pdata.bin          935496 字节
```

模块基址 `mb=0x7FF79D050000`（从 kmaplog 取）。
`.pdata` = **77958 个函数**的 (Begin, End) 边界表，可用来做"从函数起点解码"。

脚本：`inject-kit/dump_sections.py`（rdm 分块 1MB/section）。

### 19.3 PE 节表（本版）

```
.text    VA=0x00001000  VS=0x02CA336C
.rdata   VA=0x02CA5000  VS=0x006A8162
.data    VA=0x0334E000  VS=0x0AB23C6C
.pdata   VA=0x0DE72000  VS=0x000E4648
_RDATA   VA=0x0DF57000  VS=0x00000A24
.fptable VA=0x0DF58000  VS=0x00000100
.rsrc    VA=0x0DF59000  VS=0x000035F8
.reloc   VA=0x0DF5D000  VS=0x0005BC44
```

### 19.4 找 0xF88 的指令引用 — 没找到

**坑 1：capstone 的 op_str 是小写**。比 `"0x%X" % off` 永远不命中，
必须 `ins.op_str.lower()` 里找 `"0x%x" % off`。

**坑 2：x86-64 的小偏移是 1 字节 disp8**，不是 4 字节。
所以「搜 4 字节小端」对 0xA0 这类偏移永远 0 命中。两个宽度都要覆盖。

**坑 3：线性扫 .text 全是误报**（按字节推进 → 垃圾指令）。
要用 `.pdata` 的函数边界从起点解码，但这次那段代码**不在 pdata 里**
（leaf function / 无 unwind）才没覆盖到。

**结果**：

| 偏移 | 命中 | 说明 |
|---|---|---|
| `0xF88` | 26 处 | 全是别的结构里同值的 dword（`mov eax,[rcx+0xf88]` 4 字节），**不是我们的 qword 指针字段** |
| `0x5F0` | 0 | - |
| `0xA0` | 9135 处 | 常见小立即数，全是噪声 |
| `0x1958`（m_inventory） | 56 处 | 合法引用（`lea ecx,[rax+0x1958]`） |

`0x1FEC620` 那个候选：`mov eax, dword ptr [rcx+0xf88]` + `lea r8,[r8+0x50]` +
`or dword ptr [rax+r8-8], 0x7fffffff` + `cmp r9d,[rcx+0xfa0]` —— 是**另一个结构**的
0x50 步长数组遍历（dword 字段，不是我们的 qword 指针），**不是**实体 +0xF88。

**结论：`*(ent+0xF88)` 这个字段的访问代码，用「找常量偏移」找不到**——
它可能不是编译期常量（运行时计算 / 另一个对象的成员访问）。

### 19.5 动态反查（scanptr）：找到第二个引用

`scanptr <值>` = 扫全用户地址空间找「哪里存着这个值」，文件 `C:\\ProgramData\\sc_scanptr.txt`。

对一个活实体 `ent 0x13FB23F0`，`*(ent+0xF88) = 0x154B1630`：

```
scanptr 0x154B1630  ->  hits=2
  hit=0x13FB3378   （= ent+0xF88，已知，自己那个字段）
  hit=0x1541EA40   （新：另一个位置也存着同一个矩阵对象指针）
```

`0x1541EA40` 周围是 0x40 步长的对象链（`0x154B1630` / `0x154B1670` / `0x154B1740`…），
条目里存着「指针 + 0x114D000000000000」这类值，互相指来指去。
其中 `0x154B1740` 的头 16 字节出现过 ASCII `SoundIDs`（`0x734449646E756F53`）——
**这片不是矩阵数组，更像对象池 / 链表**。

再对 `0x1541EA40` 做 `scanptr` → **hits=0**（它是某对象内部的数组元素，
没有外部指针单独指向它）。

### 19.6 状态与限制

- 这批 dump 对应的是 **2026-12-19 的版本**（`mb=0x7FF79D050000`），
  游戏更新后要重新 dump（`dump_sections.py` 一条命令）。
- `dumpblk` 不能用于整节 dump（4KB/次，太慢）；`rdm` 1MB/次 0.04s 才可用。
- `scanptr` 会扫全地址空间，**最长 120 秒**，结果写到 `sc_scanptr.txt`，
  命中上限 60 个。
- 实体失效后 `*(ent+0xF88)` 变 0（对象被回收），要重新取一个活实体再查。
"""

with io.open(doc, "a", encoding="utf-8") as f:
    f.write(add)
print("doc section 19 written")
