@echo off
setlocal
cd /d "%~dp0"
set CHEFIM_ADAPTIVE_FG_ORIGINAL=1
start "" /wait "CHEFIM-Performance-Engine.exe"
