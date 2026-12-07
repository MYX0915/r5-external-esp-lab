@echo off
setlocal
set "ROOT=%~dp0..\..\"
cd /d "%ROOT%"
set "VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
if not exist "%VCVARS%" ( echo [!] vcvars64 not found & exit /b 1 )
call "%VCVARS%" >nul
if not exist bin mkdir bin
if not exist obj\imgui mkdir obj\imgui

set IMGUI=..\refs\echo_apex\imgui

echo === compiling imgui (once) ===
if not exist obj\imgui\imgui.obj (
  cl /nologo /c /EHsc /O2 /MT /DNDEBUG /I"%IMGUI%" /Fo:obj\imgui\ ^
     "%IMGUI%\imgui.cpp" "%IMGUI%\imgui_draw.cpp" "%IMGUI%\imgui_tables.cpp" ^
     "%IMGUI%\imgui_widgets.cpp" "%IMGUI%\imgui_impl_dx11.cpp" "%IMGUI%\imgui_impl_win32.cpp"
  if errorlevel 1 ( echo IMGUI BUILD FAILED & exit /b 1 )
)

echo === building ovl.exe ===
cl /nologo /EHsc /O2 /W3 /MT /DNDEBUG /utf-8 /I"%IMGUI%" ^
   /Fo:obj\ /Fd:obj\ovl.pdb /Fe:bin\ovl.exe ^
   esp-dll\ovl.cpp ^
   obj\imgui\imgui.obj obj\imgui\imgui_draw.obj obj\imgui\imgui_tables.obj ^
   obj\imgui\imgui_widgets.obj obj\imgui\imgui_impl_dx11.obj obj\imgui\imgui_impl_win32.obj ^
   dwmapi.lib user32.lib gdi32.lib
if errorlevel 1 ( echo BUILD FAILED & exit /b 1 )
echo OK bin\ovl.exe
dir /b bin\ovl.exe
