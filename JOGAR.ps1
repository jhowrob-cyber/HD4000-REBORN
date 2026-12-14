$ErrorActionPreference='Stop'
$mesaNames=@('GALLIUM_DRIVER','LP_NATIVE_VECTOR_WIDTH','LP_NUM_THREADS','MESA_NO_ERROR','MESA_VK_DEVICE_SELECT','MESA_VK_WSI_DEBUG','DXVK_FILTER_DEVICE_NAME')
function Launch-Game([bool]$software){
 $exe=(Read-Host 'Caminho completo do EXE do jogo').Trim('"')
 if(!(Test-Path -LiteralPath $exe -PathType Leaf) -or [IO.Path]::GetExtension($exe) -ne '.exe'){throw 'EXE invalido'}
 $old=@{};foreach($n in $mesaNames){$old[$n]=[Environment]::GetEnvironmentVariable($n,'Process')}
 try {
 foreach($n in $mesaNames){[Environment]::SetEnvironmentVariable($n,$null,'Process')}
 if($software){$env:GALLIUM_DRIVER='llvmpipe';$env:LP_NUM_THREADS='4';$env:MESA_VK_DEVICE_SELECT='llvmpipe'}
 Start-Process -FilePath $exe -WorkingDirectory (Split-Path -LiteralPath $exe)
 } finally {foreach($n in $mesaNames){[Environment]::SetEnvironmentVariable($n,$old[$n],'Process')}}
}

try { $mode=Read-Host '1 - Nativo (sem variaveis Mesa), 2 - Mesa CPU'; if($mode -in @('1','2')){Launch-Game ($mode -eq '2')} } catch {Write-Host $_ -ForegroundColor Red}
