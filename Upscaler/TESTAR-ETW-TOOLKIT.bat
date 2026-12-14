@echo off
cd /d "%~dp0"
where cl >nul 2>&1
if errorlevel 1 (
 call "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat"
)
cl /nologo /EHsc /std:c++20 /O2 ETW-Toolkit.cpp /Fe:ETW-Toolkit.exe /link advapi32.lib
if errorlevel 1 goto end
ETW-Toolkit.exe
logman query -ets > etw-sessoes.txt 2>&1
logman query providers Microsoft-Windows-DXGI > etw-provedores.txt 2>&1
logman query providers Microsoft-Windows-D3D9 >> etw-provedores.txt 2>&1
:end
pause
