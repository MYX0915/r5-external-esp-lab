@echo off
cd /d "%~dp0..\.."
echo === dump all highlight rows and analyse +0x30 bitmask ===
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0hl-rows.ps1" %*
pause
