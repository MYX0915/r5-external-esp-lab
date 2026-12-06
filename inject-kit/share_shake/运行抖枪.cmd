@echo off
cd /d "%~dp0"
title Apex Shake
echo ==========================================
echo   Apex Shake
echo ==========================================
echo.
echo   Hold LEFT mouse button = shake
echo   F3    toggle on / off
echo   F5    amplitude +1
echo   F6    amplitude -1
echo   END   quit
echo.
echo   No Python needed. No game memory access.
echo   Works with or without Apex running.
echo.
echo ------------------------------------------
ApexShake.exe
echo.
pause
