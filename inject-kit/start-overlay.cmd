@echo off
rem start-overlay.cmd -- 启动骨骼/护甲 overlay（喂骨器 + 渲染进程）
rem
rem 前提：
rem   1) 驱动已映射（kmap，需要提权；当前系统里是 gen 35）
rem   2) 游戏已进入对局/训练场
rem 用法：双击或在 cmd 里运行本文件
setlocal
cd /d "%~dp0"

echo [1/2] 启动喂骨器（只读，约 20Hz）...
start "skel_feed" cmd /c "python skel_feed.py 2>&1 | more"

timeout /t 3 >nul

echo [2/2] 启动渲染...
start "" ".\bin\ovl.exe"

echo.
echo 已启动。INSERT 打开菜单，END 退出 overlay。
echo 注意：不要重复运行本脚本，多个喂骨器会互相抢驱动请求文件。
echo.
pause
