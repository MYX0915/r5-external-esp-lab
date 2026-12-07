@echo off
cd /d "%~dp0..\.."
echo === mdump overlay (ImGui + D3D11 + shared memory) ===
echo   END = quit
echo   args: -fov 90  -max 400  -nohp  -nodist
if not exist bin\ovl.exe ( echo [!] bin\ovl.exe not found & pause & exit /b 1 )
start "" bin\ovl.exe %*
