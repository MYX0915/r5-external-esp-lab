@echo off
title FEATURE MENU
cd /d "%~dp0..\.."
echo === Apex feature menu ===
echo Driver must be mapped first (run qi-dong.cmd before Apex).
echo.
powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0..\..\menu.ps1" %*
if errorlevel 1 pause
