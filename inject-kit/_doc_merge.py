import io

p = r"E:\Users\MYX\Desktop\test-game\上下文衔接.md"
add = """

### 9.5 喂骨器并入 ovl.exe（单进程）+ Shift+左键门控

**一体化**：`skel_feed.py` 的全部逻辑已移植进 `ovl.exe` 的 `BoneThread`，
不再需要外部 Python，也不再需要 `naim.exe`。

```
BoneThread（每轮一次驱动往返，批量最多 128 段）
  ① 扫描块        0x40000/次，在 0x28000000-0x2C000000 与 0x46000000-0x4A000000 之间循环
                  ScanBlock：连续正交矩阵段 -> FitShift -> SkelSane -> YawOf
  ② 每实体读取    entity+0x390 取 yaw，entity+0x18C 取护甲/上限
  ③ 候选数组读取  上一轮匹配到的 4 个数组（46×0x30）
  ④ 匹配          按 yaw 最近、1:1 贪心，容差 8°
  ⑤ 关节          世界坐标 = 实体原点 + 偏移后的矩阵平移，索引表见 3.2
  ⑥ 发布          g_boneOut[]（每实体一条，含 valid/护甲），DataThread 按 Inst 取用
渲染侧           投影后仍过「头贴框顶、脚贴框底」闸，误差 > 0.55*框高 不画
```

移植时保持与 Python 版**完全一致**的判据：正交矩阵、连续 ≥46 条、
平移模长 >3 的骨骼 ≥25 根、head>neck>hip、thigh>knee>ankle、脚 0..10 等。

**高抛雷门控**：与 `nade-agent.cmd` 一致，必须 **按住 Shift + 左键** 才抬角；
松开、失去前台、准星离开边框、功能关闭 —— 任一条件不满足立即停止注入。

**公式未改动**（与 nade-agent.ps1 逐字对应，常量 1330 / 785 / 3.0 / 40 不变）：

```
D    = sqrt(dx^2 + dy^2) - 40        （D<1 时取 1）
A    = D / 3.0
B    = (dz + 0.5 * 785 * 3.0^2) / 3.0
reqV = sqrt(A^2 + B^2)               （> 1330+0.1 视为不可达，不抬角）
pitch= -atan2(B, A) * 180/pi          （抬头为负）
闭环  diff = pitch - 当前pitch；px = clamp(diff*pxPerDeg, ±30)；|diff|<=0.15 停
```

### 9.6 启动方式

```
inject-kit\\start-overlay.cmd     只启动 bin\\ovl.exe（单进程）
不要再同时跑 skel_feed.py / naim.exe —— 会争抢驱动请求文件导致互相卡死
```
"""
with io.open(p, "a", encoding="utf-8") as f:
    f.write(add)
print("doc ok")
