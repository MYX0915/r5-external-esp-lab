@echo off
title Nade Assist
cd /d "%~dp0..\.."

echo ============================================================
echo   Nade Assist - SkyNade high-arc auto pitch
echo ============================================================
echo.
echo   HOW TO USE:
echo     1. Enter training range or a match
echo     2. Hold a throwable (frag / arc star / thermite)
echo     3. Aim your crosshair at the target
echo     4. Hold SHIFT + LEFT MOUSE  -^> view auto-raises to the solved pitch
echo     5. Release left mouse to throw
echo.
echo   SOUND FEEDBACK:
echo     single high beep  = target locked
echo     double low beep   = failed (not aimed / out of range / wrong item)
echo.
echo   Close this window or press Ctrl+C to quit.
echo ============================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0nade-assist.ps1" %*

echo.
echo Exited.
pause
