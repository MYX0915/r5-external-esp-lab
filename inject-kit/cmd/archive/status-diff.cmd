@echo off
cd /d "%~dp0..\.."
echo === status effect diff (press scan skill during capture) ===
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0status-diff.ps1" %*
pause
