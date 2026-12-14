@echo off
setlocal
cd /d "%~dp0"
where cl >nul 2>&1
if errorlevel 1 for /f "usebackq delims=" %%I in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do call "%%I\VC\Auxiliary\Build\vcvars64.bat"
cl /std:c++20 /EHsc /O2 /MT ETW-SelfTest.cpp /Fe:ETW-SelfTest.exe /link d3d11.lib dxgi.lib user32.lib advapi32.lib ole32.lib
if errorlevel 1 (pause & exit /b 1)
ETW-SelfTest.exe
pause
