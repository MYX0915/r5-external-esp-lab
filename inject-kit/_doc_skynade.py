import io

p = r"E:\Users\MYX\Desktop\test-game\上下文衔接.md"
add = """

### 9.16 参数改为 SkyNade 实测值（这才是"瞬爆"那套）

11-25 的 SkyNade 工作（提交 `9a6543d` / `2933832` / `8307ebb`）已经把这套标定做完了，
之前我沿用的 12-02 脚本参数（v0=1330、g=785、fuse=3）根本不是同一套：

```
参数        旧（错）    SkyNade 实测
引信 t      3.0 s       4.0 s
初速 v0     1330        1490        （先设 1550，实测飞过头 4.2m 后修正）
重力 g      785         734
```

公式用文档 113.1 的**唯一解**：

```
A    = D / t
B    = (dh + 0.5*g*t^2) / t
reqV = hypot(A,B)          <- 命中所需初速
theta= atan2(B, A)         <- 唯一仰角，pitch = -theta
miss = (reqV - v0) * t * 0.01905   （米；正=偏近，负=飞过头）
```

`miss` 是命中指示器，屏幕上直接显示：

```
AIM -80.5deg 25.0m reqV=1488 miss=-0.1m
```

按 v0=1490 / g=734 / t=4 复算，与文档表格一致：

```
25.0m  reqV=1488  miss=-0.1m   <- 百发百中区间
29.5m  reqV=1496  miss=+0.5m
32.0m  reqV=1501  miss=+0.9m
41.0m  reqV=1522  miss=+2.5m
50.0m  reqV=1548  miss=+4.4m
```

菜单里现在有 v0 / 引信 / 重力 / 出手偏移 / 射程系数 / 高度补偿 六个滑条，
`miss` 归零就是命中。
"""
with io.open(p, "a", encoding="utf-8") as f:
    f.write(add)
print("doc ok")
