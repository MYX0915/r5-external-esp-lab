@echo off
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
cd /d E:\Users\MYX\Desktop\test-game\inject-kit
cl /nologo /LD /O2 /GS- /DNDEBUG /Fo:obj\ /Fd:obj\probe3.pdb /Fe:bin\probe3.dll esp-dll\probe3.cpp /link /ENTRY:DllMain /NODEFAULTLIB kernel32.lib
