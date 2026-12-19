@echo off
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
cd /d E:\Users\MYX\Desktop\test-game\inject-kit
cl /nologo /LD /O2 /MT /DNDEBUG /Fo:obj\ /Fe:bin\probe.dll esp-dll\probe_dll.cpp kernel32.lib
