import io

p = r"E:\Users\MYX\Desktop\test-game\上下文衔接.md"
add = """

### 9.9 修正：移植错了弹道分支（fuse -> low）

`nade-assist.ps1` 在 12-02 的提交 `c477c5b`「修正弹道公式：默认改为低抛弹道解」
里把默认弹道改成了 **low**，并在 `b9bfa0d` 记录「训练场两发两中」。
我把它搬进 C++ 时误用了 `fuse` 分支（按引信时间反解），两者差了一个量级：

```
距离    low（正确）      fuse（我移植的错的）
10 m    -4.5 deg        -84.3 deg
18 m    -8.6 deg        -79.3 deg
25 m   -12.4 deg        -75.0 deg
35 m   -18.2 deg        -69.3 deg
50 m   -29.4 deg        -61.4 deg（reqV=1342 > 1330，判为不可达 -> 完全不抬）
```

所以表现就是「视角几乎竖直往上冲」或「远一点就完全不动」。现在按 ps1 的低抛解实现：

```
D    = hypot(dx,dy) - 40          （<1 取 1）
v02  = v0^2
disc = v0^4 - g*(g*D^2 + 2*dz*v0^2)
if disc < 0 -> 不可达，不注入
u    = (v02 - sqrt(disc)) / (g*D)        <- low；high 分支是 v02 + sqrt(disc)
pitch= -atan(u) * 180/pi
```

同时保留 40 单位出手偏移（ps1 当前版本同样是 `- $LaunchOffset`）。

### 9.10 高抛雷三个真实 bug 汇总

```
① 目标未锁定      每帧按准星重选，视角一抬方框离开准星就丢目标 -> 只能抬一小段
                  （12-02 版是按下瞬间选一次并保持）
② 注入未做 nonce  每 1ms 用同一份旧 pitch 注入，一个视角周期内重复十几次
                  每注入 30px -> 严重过冲、来回抖（naim.c 用 nonce 门控）
③ 弹道分支错      fuse 而不是 low -> 近距算成 -80 deg，远距直接判不可达
```

三条都已修。公式结构本身（ps1 的 low 分支）从未改动。
"""
with io.open(p, "a", encoding="utf-8") as f:
    f.write(add)
print("doc ok")
