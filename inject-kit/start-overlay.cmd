@echo off
rem start-overlay.cmd -- 一体化 overlay：骨骼 / 护甲 / 高抛雷
rem
rem 前提：
rem   1) 驱动已映射（kmap，需要提权）
rem   2) 游戏已进入对局/训练场
rem 说明：喂骨器（堆扫描 + 关节 + 护甲）已经并入 ovl.exe，
rem       不再需要 python skel_feed.py，也不再需要 bin\naim.exe。
setlocal
cd /d "%~dp0"

echo 启动 overlay（骨骼 + 护甲 + 高抛雷，单进程）...
start "" ".\bin\ovl.exe"

echo.
echo 已启动。
echo   INSERT 菜单：真实骨骼 / 高抛雷预览 / 高抛雷自动抬角
echo   高抛雷：按住 Shift + 左键 且 准星落在敌人边框内 -> 自动抬角，松开即停
echo   END 退出
echo.
echo 注意：不要再同时运行 skel_feed.py 或 naim.exe，它们会抢驱动请求文件。
pause
