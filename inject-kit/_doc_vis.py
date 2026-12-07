import io

p = r"E:\Users\MYX\Desktop\test-game\上下文衔接.md"
add = """

### 9.18 「抬到一半就不够高」的真因：目标从绘制列表里消失

排查顺序与结论（都是实测）：

```
注入是否有效     有效。手动注入 10×(-40px) = -400px，pitch 从 +7.8 变到 -14.3，
                 即 18.1 px/deg，与默认 ppd=18.2 一致 -> 不是注入失效
内存是否刷新     刷新。同一实验里 shm->Ang[0] 实时跟随
驱动推送频率     125 Hz（骨骼扫描节流后）
```

真正的问题在**锁定查找**：

```
DrawFrame 里按 Inst 在 local[]（绘制列表）里找锁定实体
-> 视角一抬高，假人移出画面，DataThread 不再为它生成 DrawCmd
-> tgt == nullptr -> 清除锁定 -> 抬角中断
```

修法：新增全量实体位置表 `g_entPos[]`，由 DataThread 把所有**敌方**实体
（含屏幕外）的 Inst 与世界坐标都记下；手雷锁定改为在这张表里查。

```
struct EntPos { unsigned long long inst; float x, y, z; };
static EntPos g_entPos[SHM_MAXENT];
DataThread 每帧填充 -> DrawFrame 按 Inst 查 -> 锁定不再依赖可见性
```

由此得到的三条结论：
- 视角没有引擎层的角度上限问题（-80 度可达）；
- shm 的视角字段实时刷新，不存在「内存没刷新」；
- 抬不上去是因为目标被我们自己「弄丢」了。
"""
with io.open(p, "a", encoding="utf-8") as f:
    f.write(add)
print("doc ok")
