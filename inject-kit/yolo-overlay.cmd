@echo off
cd /d "%~dp0"
echo === YOLO overlay (D3D11 layered window, reads yolo_esp_v1) ===
echo   END = quit   F1 = debug
start "" bin\ovl.exe -yolo -debug
