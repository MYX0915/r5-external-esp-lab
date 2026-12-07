@echo off
cd /d "%~dp0..\.."
echo === restore context slots from backup ===
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ctx-slot.ps1" -Restore
pause
