@echo off
cd /d "%~dp0..\.."
title Apex Shake
echo ==========================================
echo   Apex Shake  (SendInput only, no game memory)
echo ==========================================
echo.
echo   Hold LMB  = shake starts
echo   F3        = toggle on/off
echo   F5 / F6   = amplitude +1 / -1
echo   END       = quit
echo.
echo   R=2, cycle 6ms, CPU about 5%%
echo   Works with or without the game running.
echo.
echo ------------------------------------------
python "%~dp0..\..\esp-dll\recoil.py" --shake-only --jitter 2 %*
echo.
pause
