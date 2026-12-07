import io

p = r"E:\Users\MYX\Desktop\test-game\上下文衔接.md"
add = """

---

## 十、已确认可用的一版（2026-12-08 凌晨，用户实测通过）

用户原话："现在对了！"——以下为这一版的完整配置，改动前请先看这一节。

### 10.1 手雷参数（12-02 那套，已验证）

```
v0        1330       （解算基准速度，同时是射程上限依据）
重力 g    785
引信 t    3.0 s
出手偏移  40 u
命中点前移 +0.8 m    （F7 加 0.2 / F6 减 0.2，按落点微调）
reach 判定 reqV <= v0*1.06
```

**关键结论：这套参数最大射程 47.1 m**；换成 SkyNade 的 `1490/734/4.0` 最大射程
只有 25.9 m，会导致靶场两侧假人 `reach=0` 完全不注入（曾误判成"只能打中间那个"）。

### 10.2 角度与闭环

```
D    = hypot(dx,dy) - 40 + 前移
A    = D / 3.0
B    = (dz + 0.5*785*3.0^2) / 3.0
reqV = hypot(A,B)            > v0*1.06 -> 不注入
pitch= -atan2(B,A)*180/pi
miss = (reqV - v0)*3.0*0.01905   （米，负=飞过头）
```

闭环：`shm->Seq` 变化才注入一次（gen35 上 `Tick` 恒为 0，不能用），
`px = clamp(diff*ppd, ±30)`，`|diff|<=0.15` 停止，`ppd` EMA 0.12 自校准
（实测灵敏度 18.1 px/deg）。

### 10.3 目标锁定

```
优先  准星落在敌方方框内（取面积最小的那个）
兜底  全量实体坐标表 g_entPos 里按方位角 ±12° + 俯仰 ±35° 选最近
      —— 不依赖是否被绘制，解决「侧边/离屏目标锁不到」
```

`g_entPos` 由 DataThread 每帧从 shm 填充（所有 kind==0 且 hp>0 的实体）。

### 10.4 性能与干扰

```
驱动推送   ~115~125 Hz（骨骼扫描节流后）
骨骼扫描   60ms/次；瞄准中(Shift+左键) 与检测到 nade-agent 活跃时降到 200ms
注意       不要同时跑 skel_feed.py / naim.exe，会抢驱动请求文件
```

### 10.5 常用诊断日志（`C:\\ProgramData\\ovl_dbg.txt`）

```
shm dump cnt=…                每 5 秒打全部实体（kind/hp/坐标/名字）
nade LOCK(box|bearing) …      锁到哪个目标
nade solve D=… dz=… reqV=… reach=… pitch=… miss=…
nade MOVING / ON_TARGET …     闭环过程与收敛
nade no-lock: nearest …       没锁上时最近的方位/俯仰差
nade feed … Hz                驱动推送频率
```
"""
with io.open(p, "a", encoding="utf-8") as f:
    f.write(add)
print("doc ok")
