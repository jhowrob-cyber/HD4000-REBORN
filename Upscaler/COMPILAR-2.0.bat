@echo off
setlocal
cd /d "%~dp0"
where cl >nul 2>&1
if errorlevel 1 if exist "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat" call "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat"
if errorlevel 1 if exist "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
where cl >nul 2>&1
if errorlevel 1 call :setup
where cl >nul 2>&1 || (echo MSVC nao encontrado & pause & exit /b 1)
rc /nologo Reborn.rc
if errorlevel 1 (echo Falha no recurso do icone & pause & exit /b 1)
cl /std:c++20 /EHsc /O2 /utf-8 Capture.cpp Reborn.res /Fe:HD4000-REBORN.exe /MT /link /SUBSYSTEM:WINDOWS /ENTRY:mainCRTStartup d3d11.lib dxgi.lib d3dcompiler.lib user32.lib gdi32.lib ole32.lib winmm.lib advapi32.lib windowsapp.lib dwmapi.lib windowscodecs.lib
if errorlevel 1 (echo Falha na compilacao & pause & exit /b 1)
echo Compilacao concluida.
pause
exit /b 0
:setup
for /f "usebackq delims=" %%I in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do call "%%I\VC\Auxiliary\Build\vcvars64.bat"
exit /b
