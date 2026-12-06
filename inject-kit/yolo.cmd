@echo off
cd /d "%~dp0"
echo === YOLO ESP (pure python, no D3D overlay) ===
echo   F1 debug   F2 team boxes   END quit
echo   args: --conf 0.40 --imgsz 640 --every 1 --fps 60
python "%~dp0bin\yolo_esp.py" %*
pause
