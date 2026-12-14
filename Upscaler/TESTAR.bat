@echo off
cd /d "%~dp0"
CHEFIM-Upscaler.exe > runtime-console.txt 2>&1
type runtime-console.txt
pause
