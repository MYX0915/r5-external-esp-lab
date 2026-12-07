import io

p = r"E:\Users\MYX\Desktop\test-game\上下文衔接.md"
add = """

### 9.15 角度公式换成 acos 反解（修"飞过头顶"）

旧公式 `atan2(B,A)` 解的是**方向**，隐含假设出手速度等于 reqV；游戏实际速度固定，
水平分量偏大 v0/reqV 倍 -> 落点超过目标。

新公式直接按固定速度反解，保证引信到期时水平距离正好为 D：

```
D      = hypot(dx,dy)（可乘射程系数）
reach  = D <= v0*T
theta  = acos(D/(v0*T))
pitch  = -theta
hEnd   = v0*sin(theta)*T - 0.5*g*T^2 - dz      <- 爆炸点相对目标的高度
```

`hEnd` 是标定指示器：`hEnd≈0` 表示正好在目标头顶爆炸，也说明 v0 标对了。
屏幕上直接显示 `AIM -79.5deg 18.5m h=+9.9m`。

不同 v0 下的读数（g=785, T=3）：

```
v0=1330：10m h=+11.1m  18.5m h=+9.9m  26m h=+8.2m  35.9m h=+5.0m
v0=1202：13.6m h=+0.9m 18.5m h=-0.0m  26m h=-1.9m  35.9m h=-5.5m
```

水平落点由构造保证准不准取决于 v0 是否等于真实出手速度；
hEnd 归零的那一发，对应的 v0 就是真实速度。
"""
with io.open(p, "a", encoding="utf-8") as f:
    f.write(add)
print("doc ok")
