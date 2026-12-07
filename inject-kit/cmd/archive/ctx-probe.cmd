@echo off
cd /d "%~dp0..\.."
echo === context row probe: different row per enemy ===
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ctx-probe.ps1" %*
pause
