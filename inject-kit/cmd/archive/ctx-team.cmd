@echo off
cd /d "%~dp0..\.."
echo === dual-field highlight: context slot + team bits ===
echo   slot2=0x45, teambits=0xFFFFFFFF
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ctx-team.ps1" %*
pause
