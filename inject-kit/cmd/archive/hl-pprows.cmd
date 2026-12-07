@echo off
cd /d "%~dp0..\.."
echo === dump all highlight rows, list postProcess (through-wall) rows ===
echo   run this in the TRAINING RANGE only
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0hl-pprows.ps1" %*
pause
