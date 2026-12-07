@echo off
cd /d "%~dp0..\.."
echo === YOLO ESP detector (capture + DirectML inference) ===
echo   shared memory: Global\yolo_esp_v1
echo   args: --conf 0.40  --imgsz 640  --every 1  --show
python "%~dp0bin\esp_detector.py" %*
