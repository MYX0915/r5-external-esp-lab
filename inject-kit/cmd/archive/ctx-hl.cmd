@echo off
cd /d "%~dp0..\.."
echo === ctx-hl : zero-pollution enemy highlight ===
echo   default context 69, maxdist 400m
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ctx-hl.ps1" %*
pause
