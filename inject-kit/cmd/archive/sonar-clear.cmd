@echo off
cd /d "%~dp0..\.."
echo === clear sonar records ===
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0sonar-hl.ps1" -Clear
pause
