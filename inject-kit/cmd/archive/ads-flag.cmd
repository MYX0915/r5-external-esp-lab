@echo off
cd /d "%~dp0..\.."
echo === find ADS-toggling flags in local player memory ===
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ads-flag.ps1" %*
pause
