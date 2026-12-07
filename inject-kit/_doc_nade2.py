import io

p = r"E:\Users\MYX\Desktop\test-game\上下文衔接.md"
add = """

### 9.1 触发方式修正：准星，不是鼠标

全屏/独占下**系统光标被锁在屏幕中心**（实测 `GetCursorPos` 恒返回 960,540），
鼠标位移是游戏自己的原始输入。所以「鼠标放进方框」在游戏里等于
「**准星在方框内**」，代码已改为用准星作为命中点。

### 9.2 与 nade-agent 的接线（照搬其公式与文件协议）

```
ovl.exe                          判断准星是否在某敌方方框内
  ├─ 命中：按 nade-agent.ps1 同一公式解仰角
  │        D  = hypot(dx,dy) - LaunchOffset(40)
  │        A  = D / Fuse(3.0)
  │        B  = (dz + 0.5*G(785)*Fuse^2) / Fuse
  │        reqV = hypot(A,B)，> V0(1330)+0.1 视为不可达（不写文件）
  │        pitch = -atan2(B,A)  （抬头为负）
  │        写 C:\\ProgramData\\sc_target.txt：pitch / pxPerDeg(18.2) / maxStepPx(30)
  └─ 未命中 / 游戏不在前台 / 功能关闭：删除该文件（naim 立即停止抬角）

naim.exe                         读 sc_target.txt，闭环驱动鼠标抬角（原有程序，未改）
```

`start-overlay.cmd` 现在会顺带拉起 `bin\\naim.exe`（若存在）。

### 9.3 仍未完成

```
武器类型门控：只有手持手雷才生效 —— 未打通（见上一节的真机读数）
  naim.exe 本身要求 Shift+左键，所以误触风险有限；
  但要真正做到「只认手雷」，仍需先拿到手持武器类型
```
"""
with io.open(p, "a", encoding="utf-8") as f:
    f.write(add)
print("doc ok")
