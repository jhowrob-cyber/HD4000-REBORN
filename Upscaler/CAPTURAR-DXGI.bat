@echo off
cd /d "%~dp0"
if not exist CHEFIM-Capture.exe (echo Compile primeiro & pause & exit /b 1)
CHEFIM-Capture.exe --dxgi > capture-dxgi-console.txt 2>&1
type capture-dxgi-console.txt
pause
