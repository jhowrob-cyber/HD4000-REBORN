@echo off
cd /d "%~dp0"
set CHEFIM_NO_SHADER_CACHE=1
start "" /wait CHEFIM-Performance-Engine.exe
