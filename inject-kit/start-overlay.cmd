@echo off
rem start-overlay.cmd -- 复现原版流程：overlay 只负责绘制，瞄准交给 nade-agent
rem
rem 前提：
rem   1) 驱动已映射（kmap，需要提权）
rem   2) 游戏已进入对局/训练场
setlocal
cd /d "%~dp0"

echo [1/2] 启动 overlay（骨骼 / 护甲 / 距离，纯绘制）...
start "" ".\bin\ovl.exe"

timeout /t 3 >nul

echo [2/2] 启动 nade-agent（原版手雷抬角：Shift+左键）...
start "Nade Agent" cmd /c "cmd\archive\nade-agent.cmd"

echo.
echo 已启动。
echo   瞄准：手持投掷物 + 准星对准目标 + 按住 Shift+左键，松开投掷
echo   菜单：INSERT  （高抛雷自动抬角默认关闭，避免和 nade-agent 抢驱动）
echo   退出：END 关 overlay；关掉 Nade Agent 黑窗口停瞄准
echo.
pause
