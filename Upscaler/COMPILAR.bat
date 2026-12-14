@echo off
cd /d "%~dp0"
set "PATH=C:\mingw64\bin;%PATH%"
where g++ >nul 2>&1 || (echo GCC nao encontrado & pause & exit /b 1)
g++ Runtime.cpp -std=c++17 -O2 -pthread -static -static-libgcc -static-libstdc++ -o CHEFIM-Upscaler.exe -ld3d11 -ldxgi -ld3dcompiler -luser32 -lgdi32 -lole32 -lwinmm -ladvapi32 -lwindowscodecs
if errorlevel 1 goto erro
g++ Capture.cpp -std=c++17 -O2 -pthread -static -static-libgcc -static-libstdc++ -o CHEFIM-Capture.exe -ld3d11 -ldxgi -ld3dcompiler -luser32 -lgdi32 -lole32 -lwinmm -ladvapi32 -lwindowscodecs
if errorlevel 1 goto erro
echo Compilado.
pause
exit /b 0
:erro
echo Falha na compilacao.
pause
exit /b 1
