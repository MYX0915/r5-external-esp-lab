import io

base = r"E:\Users\MYX\Desktop\test-game"

# ---------------- 上下文衔接.md ----------------
add1 = """

---

## 十一、对局内实测（真人）与坐标刷新率（2026-12-08 03:20）

### 11.1 真人可读，数据完整

```
[10] kind=0 hp=100 team=2  pos=(-7812,-17093,6183) name=player
[11] kind=0 hp=100 team=14 pos=(4,58,104)          name=player
框   d=23.5 kind=0 shield=75/75     （蓝甲）
框   d=74.1 kind=0 shield=50/50     （白甲）
```

真人 **hp / team / 护甲当前值与上限 / 坐标** 都能读到，护甲不是固定满值。

### 11.2 真人都叫 player，只能按 team 分敌我

```
从 LocalInst 对应的实体取 localTeam（本次是 2）
e.Team == localTeam -> 不绘制
localTeam 未知 -> 暂全当敌人
```

### 11.3 进对局后本地玩家会丢失，需要手动 setlocal

```
现象：kmaplog 里 feed scan local=0x0，overlay diag ok=0，框全部消失
定位：sc_findlocal.txt 给出候选：idx=282 inst=0x3B700010 hp=100 team=2 dz=59.6
修复：setlocal 282 1     -> local=0x3B700010，ok=1，相机恢复
```

后续可让驱动在 `ok=0` 持续 N 秒后自动重扫，或直接从 `LocalPlayer(ptr)` 表取。

### 11.4 对局内实体表会混入垃圾，必须过滤

```
cnt 能到 256（上限），其中 kind=2/3 是分类失败的条目
特征：name 为空、坐标重复 (1,0,1) / (-18,0,0)、距离 3.5m 一堆
处理：kind 2/3 直接丢弃；hp=0（player_waypoint）也丢弃
```

### 11.5 坐标刷新率实测（关键）

```
假人 origin   entity + 0x978     实测 2~3 Hz
真人 origin   entity + 0x7830    实测 单实体最快约 4 Hz
              （0x978 对真人是全 0，驱动按 0x978 -> 0x7830 -> 0x376C 顺序尝试）
对局内统计    pos update 184.5 Hz total / 117 实体，单实体最大 4.0 Hz
```

结论：**内存里的坐标本身就是 250ms 才更新一次**，而画面是 60~144fps 客户端插值。
驱动推送 113~125Hz 推的是同一份 4Hz 数据，所以加快推送/渲染都解决不了跟随问题。

### 11.6 跟随的唯一解法：提前量外推

```
绘制点 = 内存坐标 + 速度 × 提前量
速度   = 相邻两次坐标变化的位移 / 时间差（EMA 平滑）
菜单「提前量(秒)」0~0.6，默认 0.15；坐标 4Hz 对应周期 250ms，
所以实际要 0.2~0.35 秒才贴合
```

后续可选优化（暂未做）：按「距上次更新的时间」动态计算提前量，或用最近 3 点拟合速度，
代替固定提前量。
"""

with io.open(base + r"\\上下文衔接.md", "a", encoding="utf-8") as f:
    f.write(add1)

# ---------------- 主文档 ----------------
add2 = """

## 232. 对局内真人读取与坐标刷新率实测（2026-12-08 03:20）

### 232.1 真人数据链路可用

```
name    全部是 "player"（不是玩家昵称），只能靠 team 区分敌我
hp      entity + 0x330        真人 100，残血 24 都能读
team    entity + 0x340        本地队伍本次为 2，敌人 14/17/19
护甲    entity + 0x18C/0x190  实测 50/50、75/75，非固定满值
坐标    真人 entity + 0x7830；假人 entity + 0x978
```

### 232.2 进对局本地玩家会丢

```
feed scan local=0x0 -> overlay ok=0 -> 不绘制
findlocal 得到候选：idx=282 inst=0x3B700010 hp=100 team=2 cam 与 org 相差 59.6u
setlocal 282 1 后恢复
```

### 232.3 坐标刷新率（本轮最重要结论）

```
假人 +0x978   2~3 Hz
真人 +0x7830  单实体最快 4 Hz（250ms 一次）
对局内汇总    184.5 Hz / 117 实体，单实体上限 4 Hz
```

因此 ESP 的「慢半拍」不是渲染或推送频率问题，而是**坐标源本身 4Hz**；
客户端插值让画面保持 60fps 平滑，二者必然错位。解决方式是速度外推（提前量），
见 overlay 的「提前量(秒)」参数（默认 0.15，实用 0.2~0.35）。

### 232.4 对局内实体表噪声

```
kind=2/3   FeedClassify 读不到 0x478 名字指针时的默认分类，对局内可占满 256 条
           坐标重复 (1,0,1)/(-18,0,0)，距离 3.5m 一大堆 -> 必须丢弃
hp=0       player_waypoint 之类，按 hp>0 过滤
```
"""

with io.open(base + r"\\Javelin-B方向-资料与问题清单.md", "a",
              encoding="utf-8") as f:
    f.write(add2)

print("docs updated")
