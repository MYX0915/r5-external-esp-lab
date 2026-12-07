@echo off
cd /d "%~dp0..\.."
echo === YOLO ESP (pure python, GDI colour-key overlay) ===
echo   F1 debug   F2 team boxes   END quit
echo.
echo   default: --capfps 10 (~20%% of one core)
echo   smoother : --capfps 20 (~79%%)
echo   lighter  : --capfps 6  (~12%%)
echo.
echo   NOTE: the game must be in the FOREGROUND, dxcam captures the screen.
echo.
python "%~dp0..\..\esp-dll\yolo_esp.py" %*
