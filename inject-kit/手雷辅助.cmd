@echo off
chcp 65001 >nul
title 手雷高抛辅助

cd /d "%~dp0"

echo ============================================================
echo   手雷高抛辅助
echo ============================================================
echo.
echo   使用方法：
echo     1. 先进入训练场/对局
echo     2. 手持投掷物（破片雷 / 电弧星 / 铝热剂）
echo     3. 准星对准目标
echo     4. 按住 Shift + 鼠标左键  ->  视角自动抬到解算角度
echo     5. 松开左键投掷
echo.
echo   关闭此窗口或按 Ctrl+C 退出
echo ============================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0nade-assist.ps1" %*

echo.
echo 已退出。
pause
