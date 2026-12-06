@echo off
REM run-esp-lowoverhead.bat -- start the low-overhead ESP variant
REM Kills only the old yolo_esp*.py instance, then launches the fast one.

set PY=E:\Python\Python313\python.exe
set KIT=E:\Users\MYX\Desktop\test-game\inject-kit\bin

REM --- pick model ---
REM person_416 : 5.4 ms measured on this RTX 3060 Laptop, class=person only
set MODEL=E:\Users\MYX\Desktop\apex-yolo\models\person_416.onnx
REM person_640 : 8.2 ms, better small-target recall
REM set MODEL=E:\Users\MYX\Desktop\apex-yolo\models\person_640.onnx
REM comeoutside : 13.6 ms, distinguishes enemy/teammate
REM set MODEL=E:\Users\MYX\Desktop\apex-yolo\comeoutside-nophotos apex.onnx

cd /d "%KIT%"

REM kill only previous yolo_esp processes
powershell -NoProfile -Command ^
  "Get-CimInstance Win32_Process -Filter \"Name='python.exe'\" | Where-Object { $_.CommandLine -match 'yolo_esp' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"

"%PY%" -u yolo_esp_fast.py --model "%MODEL%" --crop 0.60 --capfps 15 --conf 0.40

pause
