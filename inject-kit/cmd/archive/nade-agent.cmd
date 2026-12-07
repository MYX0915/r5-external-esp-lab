@echo off
title Nade Agent
cd /d "%~dp0..\.."
echo ============================================================
echo   Nade Agent - high speed aim (C assisted)
echo ============================================================
echo.
echo   1. Enter training range
echo   2. Hold a throwable
echo   3. Aim at a target
echo   4. Hold SHIFT + LEFT MOUSE  -^> view auto-raises smoothly
echo   5. Release left mouse to throw
echo.
echo   Close this window to quit.
echo ============================================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0nade-agent.ps1" %*
echo.
pause
