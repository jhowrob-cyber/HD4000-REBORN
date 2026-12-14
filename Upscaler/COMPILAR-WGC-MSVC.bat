@echo off
setlocal
cd /d "%~dp0"
where cl >nul 2>&1
if errorlevel 1 call :setup
where cl >nul 2>&1 || (echo MSVC nao encontrado & pause & exit /b 1)
cl /std:c++20 /EHsc /O2 /utf-8 Capture.cpp /Fe:CHEFIM-Capture.exe /link d3d11.lib dxgi.lib d3dcompiler.lib user32.lib gdi32.lib ole32.lib winmm.lib advapi32.lib windowsapp.lib dwmapi.lib windowscodecs.lib
if errorlevel 1 (echo Falha na compilacao & pause & exit /b 1)
echo Compilacao concluida.
pause
exit /b 0
:setup
for /f "usebackq delims=" %%I in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do call "%%I\VC\Auxiliary\Build\vcvars64.bat"
exit /b
