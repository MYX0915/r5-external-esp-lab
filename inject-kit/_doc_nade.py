import io

p = r"E:\Users\MYX\Desktop\test-game\上下文衔接.md"
add = """

---

## 九、高抛雷预览（已实现，待补武器门控）

```
触发     光标停在某个敌方方框内（屏幕坐标命中测试，取面积最小的那个框）
绘制     从相机前 40 单位出手，按「引信到期正好落到目标身上」反解初速与仰角，
         画整条抛物线 + 落点圆圈 + 「HIGH ARC xxx m/s」文字
参数     v0=1330 单位/秒  g=785 单位/秒²  fuse=3.0 秒  出手偏移=40 单位
         （沿用 nade-assist.ps1 的实测校准值）
可达性   需要初速 > v0 时画红色并显示 OUT OF RANGE
性质     纯可视化：不按键、不改视角、不写游戏内存
开关     INSERT 菜单「高抛雷预览(悬浮)」，默认开启
代码     ovl.cpp: DrawNadePreview() + DrawFrame 里的悬浮命中测试
实测     悬浮方框 -> 绿色抛物线 + HIGH ARC 832 m/s（已截图为证）
```

**尚未完成的武器门控**：需求是「只有手持手雷类型才生效」，但本构建没打通
「当前手持武器」这条链：

```
local + 0x1D98            读到 0xC5E13B55000402AA，浮点/打包值，不是指针（旧偏移已失效）
local 0..0x8000 全扫      没有任何指向 weapon_* / grenade 字符串的指针
local + 0x478             m_iSignifierName -> "player"（说明字符串指针形式在这个构建可用）
local + 0x18B0            全 0
local + 0x1740            m_lastTossedGrenade 全 0（还没扔过雷）
```

下一步建议：用 `xref` 反查实体列表里某个武器实体地址，找出「玩家 -> 武器」的
句柄/指针字段；或按 `m_weaponClassIndex(0x15D4)` 的取值在切枪时观察变化，反推
手雷对应的 class 值。在那之前，预览对所有悬浮目标都生效（只是可视化，不影响操作）。
"""
with io.open(p, "a", encoding="utf-8") as f:
    f.write(add)
print("doc ok")
