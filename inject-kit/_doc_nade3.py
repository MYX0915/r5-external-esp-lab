import io

p = r"E:\Users\MYX\Desktop\test-game\上下文衔接.md"
add = """

### 9.4 高抛雷已并入 overlay（不再需要 naim.exe）

原来的实现是两段式：

```
nade-agent.ps1   选目标、算仰角、写 C:\\ProgramData\\sc_target.txt
naim.exe         读 sc_ang.bin 的推送视角，闭环注入鼠标抬角
                 · diff = 目标 pitch - 当前 pitch
                 · px = diff * pxPerDeg，单次夹 ±maxStep
                 · |diff| <= 0.15 停止；pxPerDeg 用「注入量/实际变化」EMA 0.12 自校准
                 · 门控 Shift + 左键
```

现在把这套闭环搬进 ovl.exe，用 shm 的 `Ang[0]`（同样是 100Hz 推送）替代 sc_ang.bin：

```
ovl.exe
  DrawFrame：准星命中敌方方框 -> 解仰角 -> g_nadeTargetPitch / Valid
             （离开方框、失去前台、功能关闭 -> Valid=0）
  NadeThread：约 1ms 一轮
             diff = target - shm->Ang[0]
             px   = clamp(diff * pxPerDeg, ±maxStep)
             SendInput(MOUSEEVENTF_MOVE, dy=px)
             自校准 pxPerDeg（EMA 0.12）
             收敛到 |diff| <= 0.15 停止
  启动时删除遗留的 sc_target.txt，旧 naim.exe 即使还开着也不会再动
```

菜单新增「高抛雷自动抬角」开关（默认开）。`start-overlay.cmd` 已改为只启动
喂骨器 + ovl.exe 两段。

实测日志：

```
nade thread start
nade hover cursor=960,540 box=(951,524)-(970,556)
nade MOVING pitch=-5.87 target=-76.76 diff=-70.89 px=-30 ppd=8.3
```

`ppd` 从 18.2 一路自校准到 8.3，说明闭环在按实际鼠标灵敏度收敛。

**仍然缺武器门控**：现在只要准星落在敌方边框内就会抬角，不区分手持武器。
```
"""
with io.open(p, "a", encoding="utf-8") as f:
    f.write(add)
print("doc ok")
