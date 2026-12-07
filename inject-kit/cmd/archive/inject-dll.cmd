@echo off
cd /d "%~dp0..\.."
echo === inject esp.dll into game process ===
echo   requires the NEW driver (with peb/inject commands) to be loaded
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0inject-dll.ps1" %*
pause
