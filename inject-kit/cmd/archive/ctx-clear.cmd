@echo off
cd /d "%~dp0..\.."
echo === restore contexts ===
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ctx-hl.ps1" -Restore
pause
