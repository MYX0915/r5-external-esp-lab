@echo off
rem start-overlay.cmd -- 骨骼 / 护甲 / 高抛雷，一体化启动
rem
rem 前提：
rem   1) 驱动已映射（kmap，需要提权；当前系统里是 gen 35）
rem   2) 游戏已进入对局/训练场
rem 说明：高抛雷的仰角解算与闭环抬角都已并入 ovl.exe，
rem       不再需要 bin\naim.exe，也不再使用 sc_target.txt。
setlocal
cd /d "%~dp0"

echo [1/2] 启动喂骨器（只读，约 45Hz）...
start "skel_feed" cmd /c "python skel_feed.py 2>&1 | more"

timeout /t 2 >nul

echo [2/2] 启动渲染 + 高抛雷...
start "" ".\bin\ovl.exe"

echo.
echo 已启动。
echo   INSERT 菜单：真实骨骼 / 高抛雷预览 / 高抛雷自动抬角
echo   高抛雷：准星落在敌人边框内 -> 自动解算并抬角，离开即停
echo   END 退出 overlay
echo.
echo 注意：不要重复运行本脚本，多个喂骨器会互相抢驱动请求文件。
pause
