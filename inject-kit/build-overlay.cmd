@echo off
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
cd /d "E:\Users\MYX\Desktop\test-game\inject-kit"
cl /nologo /O2 /W3 /utf-8 /EHsc /Fe:bin\overlay.exe /Fo:obj\ overlay\overlay.c overlay\dc_render.cpp user32.lib gdi32.lib winmm.lib d3d11.lib dxgi.lib d2d1.lib dcomp.lib dwrite.lib