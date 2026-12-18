@echo off
setlocal
set "ROOT=%~dp0"
cd /d "%ROOT%"
set "VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
call "%VCVARS%" >nul
if not exist bin mkdir bin
if not exist obj\stage mkdir obj\stage
set IMGUI=..\refs\echo_apex\imgui
echo === compiling stage obj ===
cl /nologo /c /EHsc /O2 /W3 /utf-8 /MT /DNDEBUG /DESP_STAGE_NOINIT /I"%IMGUI%" ^
   /Fo:obj\stage\ /Fd:obj\stage\esp_stage.pdb esp-dll\esp_hpjy.cpp
if errorlevel 1 ( echo STAGE OBJ FAILED & exit /b 1 )
echo === linking esp_stage.dll ===
cl /nologo /LD /EHsc /O2 /MT /DNDEBUG /Fo:obj\stage\ /Fd:obj\stage\esp_stage.pdb ^
   /Fe:bin\esp_stage.dll ^
   obj\stage\esp_hpjy.obj ^
   obj\imgui\imgui.obj obj\imgui\imgui_draw.obj obj\imgui\imgui_tables.obj ^
   obj\imgui\imgui_widgets.obj obj\imgui\imgui_impl_dx11.obj obj\imgui\imgui_impl_win32.obj ^
   d3d11.lib dxgi.lib user32.lib gdi32.lib
if errorlevel 1 ( echo STAGE BUILD FAILED & exit /b 1 )
echo OK bin\esp_stage.dll
dir /b bin\esp_stage.dll
