@echo off
setlocal
set "ROOT=%~dp0"
cd /d "%ROOT%"
set "VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
if not exist "%VCVARS%" ( echo [!] vcvars64 not found & exit /b 1 )
call "%VCVARS%" >nul
if not exist bin mkdir bin
echo === building ovl.exe ===
cl /nologo /EHsc /O2 /W3 /utf-8 /MT /DNDEBUG ^
   /Fo:obj\ /Fd:obj\ovl.pdb /Fe:bin\ovl.exe ^
   esp-dll\ovl.cpp user32.lib gdi32.lib
if errorlevel 1 ( echo BUILD FAILED & exit /b 1 )
echo OK bin\ovl.exe
dir /b bin\ovl.exe
