@echo off
cd /d "%~dp0..\.."
echo === restore context slot + team bits ===
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ctx-team.ps1" -Restore
pause
