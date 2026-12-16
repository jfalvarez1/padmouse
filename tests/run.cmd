@echo off
setlocal
set PATH=C:\msys64\ucrt64\bin;%PATH%
cd /d "%~dp0"
gcc -O2 -Wall -Wextra -o test_settings.exe test_settings.c -lsetupapi -lwinusb -lhid -lshell32 -luser32 -lgdi32 -lwinmm
if errorlevel 1 exit /b 1
.\test_settings.exe ..\switch2mouse.ini
