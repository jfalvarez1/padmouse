@echo off
setlocal
set PATH=C:\msys64\ucrt64\bin;%PATH%
cd /d "%~dp0"
gcc -O2 -s -static -Wall -Wextra -mwindows -municode -o switch2mouse.exe switch2mouse.c -lsetupapi -lwinusb -lhid -lshell32 -luser32 -lgdi32 -lwinmm
if errorlevel 1 exit /b 1
echo built switch2mouse.exe
