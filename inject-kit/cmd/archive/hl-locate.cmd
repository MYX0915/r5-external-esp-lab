@echo off
cd /d "%~dp0..\.."
echo === locate highlight table + clone row50 recipe ===
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0hl-locate.ps1" %*
pause
