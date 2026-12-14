@echo off
setlocal
set "B=%ProgramFiles%\BraveSoftware\Brave-Browser\Application\brave.exe"
if not exist "%B%" set "B=%LOCALAPPDATA%\BraveSoftware\Brave-Browser\Application\brave.exe"
if not exist "%B%" (echo Brave nao encontrado. Instale o Brave Browser e tente novamente. & pause & exit /b 1)
set "TARGET=%~1"
if not defined TARGET (
  set "TARGET=brave://gpu"
  echo Modo experimental: use somente testes locais, sem contas ou dados pessoais.
  choice /m "Continuar"
  if errorlevel 2 exit /b
) else (
  echo Abrindo o destino WebGPU confirmado pelo launcher.
)
start "" "%B%" --user-data-dir="%LOCALAPPDATA%\Chefim-WebGPU" --enable-unsafe-webgpu --ignore-gpu-blocklist --use-webgpu-adapter=d3d11 --force-webgpu-compat --use-angle=d3d11 "%TARGET%"
