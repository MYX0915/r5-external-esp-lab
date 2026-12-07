@echo off
setlocal
set "ROOT=%~dp0..\..\"
cd /d "%ROOT%"
set "VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
if not exist "%VCVARS%" ( echo [!] vcvars64 not found & exit /b 1 )
call "%VCVARS%" >nul
if not exist bin mkdir bin
echo === building esp.dll ===
cl /nologo /LD /EHsc /O2 /W3 /utf-8 /MT /DNDEBUG ^
   /Fo:obj\ /Fd:obj\esp.pdb /Fe:bin\esp.dll ^
   esp-dll\esp.cpp user32.lib gdi32.lib
if errorlevel 1 ( echo BUILD FAILED & exit /b 1 )
echo OK bin\esp.dll
dir /b bin\esp.dll
