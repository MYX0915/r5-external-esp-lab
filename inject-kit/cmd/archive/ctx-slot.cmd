@echo off
cd /d "%~dp0..\.."
echo === write only slot N of highlight contexts ===
echo   default: slot 2, context 69
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ctx-slot.ps1" %*
pause
