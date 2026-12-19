@echo off
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
cd /d E:\Users\MYX\Desktop\test-game\inject-kit
cl /nologo /LD /Od /GS- /DNDEBUG /Fo:obj\ /Fd:obj\test_tramp.pdb /Fe:bin\test_tramp.dll esp-dll\test_tramp.cpp
