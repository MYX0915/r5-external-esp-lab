@echo off
rem map-driver.cmd -- map mdump.sys with KDU (requires administrator)
rem
rem success criterion: kdu prints "Shellcode result: NTSTATUS (0x0)"
rem and kmaplog.txt gets an "=== entry ===" line
setlocal enabledelayedexpansion
cd /d "%~dp0"

set KDU=kdu.exe
set DRV=mdump.sys
set LOG=C:\ProgramData\kmaplog.txt

net session >nul 2>&1
if errorlevel 1 (
    echo [!] administrator required - right click and run as admin
    exit /b 1
)

if not exist "%KDU%" ( echo [!] missing kdu.exe & exit /b 1 )
if not exist "%DRV%" ( echo [!] missing mdump.sys & exit /b 1 )
if not exist "drv64.dll" ( echo [!] missing drv64.dll - must sit next to kdu.exe & exit /b 1 )

echo [1/3] provider list
"%KDU%" -list 2>&1 | findstr /C:"Provider" 
echo.

echo [2/3] mapping driver
del /f /q "%LOG%" >nul 2>&1

set OK=0
for %%P in (2 0 1 6 11 14 26 30 33 55 62 65) do (
    if !OK!==0 (
        echo   -- try provider %%P
        "%KDU%" -prv %%P -scv 1 -map "%DRV%" >"%TEMP%\kdu_try.txt" 2>&1
        findstr /C:"Shellcode result: NTSTATUS (0x0)" "%TEMP%\kdu_try.txt" >nul
        if !errorlevel!==0 (
            echo   ++ provider %%P ok
            set OK=1
            echo %%P > kdu_prv.txt
        ) else (
            findstr /C:"0xC0000035" "%TEMP%\kdu_try.txt" >nul && echo      driver object name collision
            findstr /C:"0xC0000022" "%TEMP%\kdu_try.txt" >nul && echo      access/signature denied
            findstr /C:"0xC000009A" "%TEMP%\kdu_try.txt" >nul && echo      insufficient resources
        )
    )
)

if !OK!==0 (
    echo [!] all providers failed, last output:
    type "%TEMP%\kdu_try.txt"
    exit /b 1
)

echo.
echo [3/3] verify kmaplog
if exist "%LOG%" (
    findstr /C:"=== entry ===" "%LOG%" | find /c "=== entry ===" >"%TEMP%\ent.txt"
    set /p ENT=<"%TEMP%\ent.txt"
    echo   entry count = !ENT!
    if !ENT! GTR 1 echo   [!] multiple instances - reboot recommended
) else (
    echo   [!] kmaplog not created yet - driver is mapped, log starts when the game runs
)

echo.
echo done. start Apex, then run start-overlay.cmd
endlocal
