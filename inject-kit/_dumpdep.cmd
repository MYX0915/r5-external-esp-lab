@echo off
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
cd /d E:\Users\MYX\Desktop\test-game\inject-kit
dumpbin /dependents bin\esp_hpjy.dll
