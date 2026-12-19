import io

base = r"E:\Users\MYX\Desktop\test-game"

add = """

---

## 十二、映射器换成 KDU（2026-12-11）

```
旧   kdmapper\x64\Release\kdmapper_Release.exe
新   bin\\kdu.exe     （hfiref0x/KDU v1.5.0，从源码本地编译）
```

### 12.1 为什么不是直接下载 release

KDU v1.5.0 的 GitHub Release **只提供源码包**（`assets` 为空），没有现成 exe。
本地编译步骤（已执行成功）：

```
下载 https://github.com/hfiref0x/KDU/archive/refs/tags/v1.5.0.zip
解压到 inject-kit\\tools\\KDU-1.5.0
工程默认 PlatformToolset=v145（本机没有），编译时覆盖为 v143：
  msbuild Source\\KDU.sln /p:Configuration=Release /p:Platform=x64 /p:PlatformToolset=v143
产物 Source\\Hamakaze\\output\\x64\\Release\\kdu.exe  -> 复制到 bin\\kdu.exe
```

注意：必须用 **.sln 编译**，直接编译 .vcxproj 会因为 `$(SolutionDir)` 为空
而找不到 `Shared\\minirtl\\minirtl.h`。

### 12.2 start-all.ps1 的改动

```
首选   bin\\kdu.exe -prv <id> -map bin\\mdump.sys
       provider 从 bin\\kdu_prv.txt 读（没有则默认 6）
       失败时自动尝试 11/14/26/30/33/55/62/65，成功后把可用号写回 kdu_prv.txt
兜底   kdmapper（KDU 不可用或全部 provider 失败时）
判定   仍然以 kmaplog.txt 里 '=== entry ===' 的条数为准（1 条 = 单实例成功）
```

首次使用前建议用管理员执行一次 `bin\\kdu.exe -list`，把本机可用的 provider 编号
写进 `bin\\kdu_prv.txt`，可以跳过自动试探。

### 12.3 关于「CR3 加密导致坐标延迟」的判断

结论：**CR3/影子页表不太可能是「慢半拍」的主因**，但它能解释「读不到」（骨骼 0）。

```
CR3 是页目录基址寄存器，切换 CR3 = 换整个地址空间
反作弊的 CR3 保护/影子 CR3 会让外部读取落在「另一份」页表上
典型表现：读到 0 / 读到固定旧快照 / 两份数据来回跳
         —— 是「不一致」，不是「平滑但延迟」
```

而实测现象是：单实体坐标约 4 Hz 变化、画面 60~144 fps 平滑。
这更像下面三种，按可能性排序：

```
① 服务端 tick + 客户端插值：渲染位置超前于 m_vecOrigin（所有外部 ESP 都有）
② 读到的不是渲染用的那份变换（origin 副本 vs 插值后的位置）
③ 反作弊的诱饵副本：实体结构被复制一份、低频同步，外部读到的是副本
```

区分实验（尚未做）：

```
同一帧内同时读 m_vecOrigin / 候选插值字段 / 渲染矩阵的平移
  三者都 ~4Hz 且一致  -> 数据源本身低频（tick 或副本）
  矩阵 60Hz 而 origin 4Hz -> 我们读错了字段，换字段即可
连续 1 秒读同一实体 1000 次，数变化次数与跳变规律
  ≈20 次且等间隔 -> 网络 tick
  ≈4  次          -> 另有低频副本
```
"""

with io.open(base + r"\\上下文衔接.md", "a", encoding="utf-8") as f:
    f.write(add)
print("doc ok")
