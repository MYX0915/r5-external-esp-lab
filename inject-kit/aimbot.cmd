@echo off
cd /d "%~dp0"
echo === starting aim2 agent ===
start "" /min "%~dp0bin\aim2.exe" 18.2 40 0x06 1
timeout /t 1 /nobreak >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0aimbot.ps1" %*
pause
