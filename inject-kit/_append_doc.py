import io

p = r"E:\Users\MYX\Desktop\test-game\Javelin-B方向-资料与问题清单.md"
sec = """

---

## 231. 骨骼终于对上：真骨架数组、索引对齐、overlay 不可见的真正原因（2026-12-07 23:20）

### 231.1 之前用的那份数组不是骨架

```
0x2733CFC0（第 228/229 节的主力）
  包围盒 86 x 93 x 83，近乎立方体，不是人形
  1/2/3/4 号骨骼平移完全相同 (-3, 0, -65)；87 与 92、88 与 93 也重合

原因：scanmat 的判据只有「连续 40+ 条正交矩阵」
      零填充块（z0=0、z4=5、其余全 0）同样能过，被当成骨架
      随后用分位数包围盒 + K 缩放 + 脚部锚定硬套，才勉强像人
```

### 231.2 真骨架数组的判定（本构建已验证）

```
① 每实体独立一份，逐帧刷新（同一批数组两次读，yaw 会漂移 -> 活体数据）
② 46 根真骨骼，其后是恒等填充（r0=(1,0,0)、平移 0），整段约 69 条
③ 平移是世界单位、相对实体原点、脚在 z=0
   世界 = 实体原点 + 平移        （不需要 yaw、不需要缩放、不需要锚定）
④ 旋转已烘焙进矩阵：某骨骼 row1 的 atan2(m[6], m[4]) 等于实体 yaw
   （entity + 0x390 第 2 个 float），三个样本 147.8 / 225.0 / 210.7 全中
⑤ 高度剖面判据（锚在矩阵连续段起点）：
   z[0]~0 根 | z[4] 髋 28..44 | z[12] 头 52..62
   z[27] 大腿 26..38 | z[29] 踝 0..8
   且 head > neck > hip，thigh > knee > ankle
```

### 231.3 关节索引表（相对连续段起点）

| 关节 | 下标 | 关节 | 下标 |
|---|---|---|---|
| 头 | 12 | 右肩 | 21 |
| 颈 | 11 | 右肘 | 23 |
| 髋 | 4 | 右腕 | 25 |
| 左肩 | 14 | 左大腿 | 27 |
| 左肘 | 16 | 左膝 | 28 |
| 左腕 | 18 | 左踝 | 29 |
| 右大腿 | 30 | 右膝 | 31 |
| 右踝 | 32 | | |

```
踩过的坑：scanmat 返回的地址可能落在数组内部，差 1 个矩阵（0x30）
         整体就错位一根骨骼
         症状：腿比身体宽、手臂交叉成 X、头顶多一条竖线
         修法：往上找「正交矩阵连续段的起点」，再在段内搜索最佳对齐偏移
```

### 231.4 overlay 一直「看不见」的真正原因

不是关节坐标的问题。四种窗口写法实测，GDI BitBlt(CAPTUREBLT) 与 DXGI 抓图都验证：

```
A 普通 topmost 窗口（洋红填充）        可见像素 0
B 分层窗口 + 黑色色键 + 白矩形          可见像素 0
C 挂到游戏窗口下（GWLP_HWNDPARENT）     可见像素 0
D ovl 同款 alpha + DwmExtendFrame     可见像素 0
```

关键证据：

```
WindowFromPoint(1000,500) -> 我们自己的窗口（z-order 第 14，游戏第 39）
游戏 DWMWA_CLOAKED = 0（没有被 DWM 隐藏）
GetPixel(1000,500)       -> 游戏地面的颜色，不是我们窗口的颜色
```

即：窗口在 z-order 里在游戏之上、DWM 也没隐藏它，但显示器呈现的是游戏 ——
游戏的呈现链在桌面合成层之上（独占全屏 / 独立翻转 / MPO 硬件平面）。

**最终生效的写法**（`esp-dll/ovl.cpp` 一直在用，只是之前没人对比过）：

```cpp
CreateWindowExA(WS_EX_LAYERED | WS_EX_TOOLWINDOW | WS_EX_TRANSPARENT |
                WS_EX_NOACTIVATE, cls, title, WS_POPUP, 0,0,w,h, ...)
SetWindowLongPtrA(hwnd, GWLP_HWNDPARENT, (LONG_PTR)game);   // 挂成游戏的子窗口
SetLayeredWindowAttributes(hwnd, 0, 255, LWA_ALPHA);        // 整体 alpha，不是色键
MARGINS m = {-1,-1,-1,-1}; DwmExtendFrameIntoClientArea(hwnd, &m);
```

补充：给 `r5apex_dx12.exe` 打 `~ DISABLEDXMAXIMIZEDWINDOWEDMODE`
（`HKCU\\Software\\Microsoft\\Windows NT\\CurrentVersion\\AppCompatFlags\\Layers`）
可关闭全屏优化，重启游戏后生效，属于纯 Windows 兼容性设置。

### 231.5 当前实现（渲染走 D3D11，数据走只读驱动）

```
skel_feed.py
  只读驱动 -> scanmat 候选 -> 连续段内搜索对齐偏移 -> 按 yaw 1:1 匹配实体
  -> 15 个世界坐标关节写入 %TEMP%\\skel_feed.dat
  （命名段跨进程打不开，实测 OpenFileMapping 拿不到，改用文件背衬映射）

esp-dll/ovl.cpp
  读同一份文件快照 -> 按实体 Inst 取关节 -> 自己的 W2S 投影
  -> ImGui 画 9 条线 + 头部圆圈（INSERT 菜单含「真实骨骼」开关）
  布局：头 24 字节 + 实体 196 字节 x 32 = 6296 字节

关节顺序（两侧必须一致）：
  0 头 1 颈 2 髋 3/4/5 左肩肘腕 6/7/8 右肩肘腕
  9/10/11 左髋膝踝 12/13/14 右髋膝踝
```

### 231.6 已知缺口与下一步

```
① scanmat 目前只暴露 2 份真数组，训练场有 7 个假人
   其余候选全是零填充块（z0=0、z4=5、rows 全 0）
   -> 实际只有 1~2 个假人有骨架，其余只有方框

② 补齐覆盖的正确做法（第 227 节的线索）
   owner 结构：owner+0x08 = 骨骼数组指针，§227 一次扫到 34 个实例
   枚举方式一：xref 在 0x40000000 段按 48MB/1s 反查「指向数组的 qword」
   枚举方式二：findstr 搜 owner 指纹 0x200100493F800000（8 字节）
   拿到全部 owner 后逐个读 owner+0x08，即可得到每实体一份数组

③ yaw 匹配有 ±4° 漂移，已用 1:1 贪心分配，避免两份相邻 yaw 抢同一份数组

④ 真骨架目前只在训练场验证过（假人站姿）；需要一张移动/蹲伏的实测图
   确认它跟随动作（数据链路是逐帧活体缓冲，理论上必然跟随）
```
"""
with io.open(p, "a", encoding="utf-8") as f:
    f.write(sec)
print("appended", len(sec), "chars")
