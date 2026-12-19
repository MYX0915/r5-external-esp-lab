@echo off
setlocal
set "ROOT=%~dp0"
cd /d "%ROOT%"
set "VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
if not exist "%VCVARS%" ( echo [!] vcvars64 not found & exit /b 1 )
call "%VCVARS%" >nul
if not exist bin mkdir bin
if not exist obj mkdir obj
set IMGUI=..\refs\echo_apex\imgui
if not exist obj\imgui\imgui.obj (
  echo === compiling imgui ===
  if not exist obj\imgui mkdir obj\imgui
  cl /nologo /c /EHsc /O2 /MT /DNDEBUG /I"%IMGUI%" /Fo:obj\imgui\ ^
     "%IMGUI%\imgui.cpp" "%IMGUI%\imgui_draw.cpp" "%IMGUI%\imgui_tables.cpp" ^
     "%IMGUI%\imgui_widgets.cpp" "%IMGUI%\imgui_impl_dx11.cpp" "%IMGUI%\imgui_impl_win32.cpp"
  if errorlevel 1 ( echo IMGUI BUILD FAILED & exit /b 1 )
)
echo === building esp_hpjy.dll ===
cl /nologo /LD /EHsc /O2 /W3 /utf-8 /MT /DNDEBUG /I"%IMGUI%" ^
   /Fo:obj\ /Fd:obj\esp_hpjy.pdb /Fe:bin\esp_hpjy.dll ^
   esp-dll\esp_hpjy.cpp ^
   obj\imgui\imgui.obj obj\imgui\imgui_draw.obj obj\imgui\imgui_tables.obj ^
   obj\imgui\imgui_widgets.obj obj\imgui\imgui_impl_dx11.obj obj\imgui\imgui_impl_win32.obj ^
   d3d11.lib dxgi.lib user32.lib gdi32.lib
if errorlevel 1 ( echo BUILD FAILED & exit /b 1 )
echo OK bin\esp_hpjy.dll
dir /b bin\esp_hpjy.dll
