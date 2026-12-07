@echo off
cd /d "%~dp0..\.."
echo === sonar_detected highlight (route A) ===
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0sonar-hl.ps1" %*
pause
