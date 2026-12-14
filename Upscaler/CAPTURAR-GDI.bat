@echo off
cd /d "%~dp0"
if not exist CHEFIM-Capture.exe (echo Compile primeiro & pause & exit /b 1)
echo Selecione o jogo com F8 em 10 segundos.
CHEFIM-Capture.exe --gdi > capture-gdi-console.txt 2>&1
type capture-gdi-console.txt
pause
