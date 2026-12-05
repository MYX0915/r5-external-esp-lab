@echo off
cd /d "%~dp0"
echo === external overlay ESP ===
echo   F8 to exit
echo   if boxes are offset, adjust -FovH (try 85 / 90 / 95 / 100)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0esp-overlay.ps1" -ShowHealth -Debug %*
