@echo off
cd /d "%~dp0..\.."
echo === Apex recoil compensation (punch angle, read-only driver) ===
echo.
echo   pitch 0.045   yaw 0.055   sens 2.5   mode inc
echo.
echo   UP / DOWN      pitch +/-0.01
echo   LEFT / RIGHT   yaw   +/-0.01
echo   PgUp / PgDn    smooth +/-0.1
echo   F3             toggle on/off
echo   END            quit
echo.
python "%~dp0..\..\esp-dll\recoil.py" %*
