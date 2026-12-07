@echo off
rem start-overlay.cmd -- 启动骨骼/护甲/高抛雷 overlay
rem
rem 前提：
rem   1) 驱动已映射（kmap，需要提权；当前系统里是 gen 35）
rem   2) 游戏已进入对局/训练场
rem 用法：双击运行，或在本目录 cmd 里执行
setlocal
cd /d "%~dp0"

echo [1/3] 启动喂骨器（只读，约 45Hz）...
start "skel_feed" cmd /c "python skel_feed.py 2>&1 | more"

timeout /t 2 >nul

echo [2/3] 启动 naim.exe（高抛雷抬角执行器，可选）...
if exist ".\bin\naim.exe" (
    start "" ".\bin\naim.exe"
) else (
    echo     bin\naim.exe 不存在，跳过（只画弹道、不自动抬角）
)

timeout /t 1 >nul

echo [3/3] 启动渲染...
start "" ".\bin\ovl.exe"

echo.
echo 已启动。
echo   INSERT 菜单：真实骨骼 / 高抛雷预览(准星停在敌方边框内触发)
echo   高抛雷：准星落在敌人边框内 -> 写 sc_target.txt -> naim.exe 抬角
echo   END 退出 overlay
echo.
echo 注意：不要重复运行本脚本，多个喂骨器会互相抢驱动请求文件。
pause
