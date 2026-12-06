@echo off
cd /d "%~dp0"
echo === recoil compensation (punch angle) ===
echo   F3 toggle   END quit
echo   first time:  python bin\recoil.py --dry-run
echo   live:        python bin\recoil.py --sens 3.0
python "%~dp0bin\recoil.py" %*
pause
