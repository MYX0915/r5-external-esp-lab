@echo off
cd /d "%~dp0..\.."
echo === ReconScan RUI catch (real match only) ===
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0rui-catch.ps1" %*
pause
