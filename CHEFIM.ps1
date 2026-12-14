$ErrorActionPreference='Stop'
$root=Join-Path $env:LOCALAPPDATA 'ChefimHD4000'
New-Item -ItemType Directory -Force $root | Out-Null
$backup=Join-Path $root 'backup.json'
$plan='cf202600-1234-4567-8901-123456789013'
$settings=@(@{Path='HKCU:\Software\Microsoft\GameBar';Name='AutoGameModeEnabled';Value=1},@{Path='HKCU:\System\GameConfigStore';Name='GameDVR_Enabled';Value=0},@{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR';Name='AppCaptureEnabled';Value=0})
function PowerCfg { & powercfg.exe @args; if($LASTEXITCODE -ne 0){throw "powercfg falhou: $args"} }
function Save-State {
 if(Test-Path $backup){throw 'Backup existente. Restaure antes de aplicar novamente.'}
 $active=([regex]::Match((& powercfg /getactivescheme | Out-String),'[a-fA-F0-9]{8}(-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}')).Value
 if(!$active){throw 'Plano atual nao identificado'}
 if((& powercfg /list | Out-String) -match $plan){throw 'Plano Chefim ja existe; nao sera sobrescrito.'}
 $values=@(foreach($s in $settings){$k=Get-Item $s.Path -ErrorAction SilentlyContinue; $exists=$null -ne $k -and $k.GetValueNames() -contains $s.Name; @{Path=$s.Path;Name=$s.Name;Exists=$exists;Value=if($exists){$k.GetValue($s.Name)}else{$null};Kind=if($exists){$k.GetValueKind($s.Name).ToString()}else{$null}}})
 @{Active=$active;Values=$values} | ConvertTo-Json -Depth 6 | Set-Content $backup -Encoding UTF8
}
function Restore-State {
 if(!(Test-Path $backup)){throw 'Nenhum backup Chefim encontrado'}
 $b=Get-Content $backup -Raw | ConvertFrom-Json
 PowerCfg /setactive $b.Active
 foreach($s in $b.Values){if($s.Exists){New-Item -Path $s.Path -Force | Out-Null; New-ItemProperty -Path $s.Path -Name $s.Name -Value $s.Value -PropertyType $s.Kind -Force | Out-Null}else{if(Test-Path $s.Path){Remove-ItemProperty -Path $s.Path -Name $s.Name -ErrorAction SilentlyContinue}}}
 if((& powercfg /list | Out-String) -match $plan){PowerCfg /delete $plan}
 Remove-Item $backup
 Write-Host 'Configuracoes anteriores restauradas.' -ForegroundColor Green
}
function Apply-Profile {
 Save-State
 try {
 $b=Get-Content $backup -Raw | ConvertFrom-Json
 PowerCfg /duplicatescheme $b.Active $plan
 PowerCfg /changename $plan 'CHEFIM HD4000'
 PowerCfg /setacvalueindex $plan SUB_PROCESSOR PROCTHROTTLEMIN 5
 PowerCfg /setacvalueindex $plan SUB_PROCESSOR PROCTHROTTLEMAX 100
 PowerCfg /setactive $plan
 foreach($s in $settings){New-Item -Path $s.Path -Force | Out-Null; New-ItemProperty -Path $s.Path -Name $s.Name -Value $s.Value -PropertyType DWord -Force | Out-Null}
 Write-Host 'Perfil aplicado. Teste conectado a tomada.' -ForegroundColor Green
 } catch {Write-Warning $_; Restore-State; throw 'Aplicacao interrompida'}
}
function Report {
 $file=Join-Path $root ('diagnostico-'+(Get-Date -Format yyyyMMdd-HHmmss)+'.txt')
 & {Get-CimInstance Win32_Processor | Select Name,NumberOfCores,NumberOfLogicalProcessors | Format-List; Get-CimInstance Win32_PhysicalMemory | Select DeviceLocator,Capacity,Speed,ConfiguredClockSpeed | Format-Table; Get-CimInstance Win32_VideoController | Select Name,DriverVersion,CurrentHorizontalResolution,CurrentVerticalResolution | Format-List; Get-CimInstance Win32_PnPSignedDriver | Where-Object DeviceClass -eq 'DISPLAY' | Select DeviceName,DriverVersion,IsSigned,InfName | Format-List; & powercfg /getactivescheme; Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\OpenGLDrivers' -ErrorAction SilentlyContinue | Format-List; Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\OpenGLDrivers' -ErrorAction SilentlyContinue | Format-List Name; Get-ChildItem Env: | Where-Object Name -match '^(MESA|GALLIUM|LP_|VK_)' | Format-Table} | Out-String -Width 180 | Tee-Object -FilePath $file | Write-Host
 Write-Host "Relatorio: $file"
}

$mesaNames=@('GALLIUM_DRIVER','LP_NATIVE_VECTOR_WIDTH','LP_NUM_THREADS','MESA_NO_ERROR','MESA_VK_DEVICE_SELECT','MESA_VK_WSI_DEBUG','DXVK_FILTER_DEVICE_NAME')
$envBackup=Join-Path $root 'mesa-env-backup.json'
function Clear-MesaGlobal {
 if(Test-Path $envBackup){throw 'Backup Mesa existente. Restaure antes de repetir.'}
 $rows=@(foreach($scope in @('Machine','User')){foreach($name in $mesaNames){$v=[Environment]::GetEnvironmentVariable($name,$scope);if($null -ne $v){@{Scope=$scope;Name=$name;Value=$v}}}})
 ConvertTo-Json -InputObject $rows -Depth 4 | Set-Content $envBackup -Encoding UTF8
 foreach($r in $rows){[Environment]::SetEnvironmentVariable($r.Name,$null,$r.Scope)}
 foreach($name in $mesaNames){[Environment]::SetEnvironmentVariable($name,$null,'Process')}
 Write-Host 'Variaveis removidas. Reinicie o Windows antes de testar jogos.'
}
function Restore-MesaGlobal {
 if(!(Test-Path $envBackup)){throw 'Backup Mesa inexistente'}
 foreach($r in @(Get-Content $envBackup -Raw | ConvertFrom-Json)){if($r.Name -notin $mesaNames -or $r.Scope -notin @('Machine','User')){throw 'Backup invalido'};[Environment]::SetEnvironmentVariable($r.Name,[string]$r.Value,[string]$r.Scope)}
 Remove-Item $envBackup
 Write-Host 'Variaveis restauradas. Reinicie o Windows.'
}
function Memory-Report {
 Get-CimInstance Win32_OperatingSystem | Select @{n='RAM total MB';e={[math]::Round($_.TotalVisibleMemorySize/1024)}},@{n='RAM livre MB';e={[math]::Round($_.FreePhysicalMemory/1024)}} | Format-List | Out-Host
 Get-Process | Sort-Object WorkingSet64 -Descending | Select -First 10 Name,@{n='RAM MB';e={[math]::Round($_.WorkingSet64/1MB)}} | Format-Table | Out-Host
 Get-CimInstance Win32_Processor | Select Name,CurrentClockSpeed,MaxClockSpeed,LoadPercentage | Format-List | Out-Host
}
function Measure-Session {
 $duration=0
 if(-not [int]::TryParse((Read-Host 'Duracao em segundos (10-600)'),[ref]$duration) -or $duration -lt 10 -or $duration -gt 600){throw 'Duracao invalida'}
 $label=Read-Host 'Nome do teste (ex: DX11-720p)'
 $file=Join-Path $root ('telemetria-'+(Get-Date -Format yyyyMMdd-HHmmss)+'.csv')
 $gpuClass='Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine'
 $gpuAvailable=$null -ne (Get-CimClass -ClassName $gpuClass -ErrorAction SilentlyContinue)
 $clock=[Diagnostics.Stopwatch]::StartNew()
 Write-Host 'Inicie ou retorne ao jogo. Ctrl+C interrompe; amostras anteriores ficam salvas.'
 while($clock.Elapsed.TotalSeconds -lt $duration){
  $os=Get-CimInstance Win32_OperatingSystem
  $cpu=Get-CimInstance Win32_Processor | Select-Object -First 1
  $gpu=$null
  if($gpuAvailable){try{$engines=@(Get-CimInstance $gpuClass | Where-Object Name -match 'engtype_3D');if($engines.Count){$gpu=($engines | Measure-Object UtilizationPercentage -Maximum).Maximum}}catch{$gpuAvailable=$false}}
  [pscustomobject]@{Time=(Get-Date -Format o);Test=$label;ElapsedSec=[math]::Round($clock.Elapsed.TotalSeconds,1);CpuPercent=$cpu.LoadPercentage;CpuMHzWmi=$cpu.CurrentClockSpeed;RamFreeMB=[math]::Round($os.FreePhysicalMemory/1024);RamUsedMB=[math]::Round(($os.TotalVisibleMemorySize-$os.FreePhysicalMemory)/1024);Gpu3DEngineMaxPercent=$null;GpuCounterRaw=$gpu;GpuCounterStatus='Nao validado em WDDM 1.3'} | Export-Csv -Path $file -Append -NoTypeInformation -Encoding UTF8
  Start-Sleep -Seconds 2
 }
 Write-Host "CSV: $file" -ForegroundColor Green
}
function Resolution-Guide {
 Write-Host 'Configure manualmente dentro do jogo; nenhuma resolucao do Windows sera alterada.'
 foreach($r in @(@(1366,768),@(1280,720),@(960,540),@(800,450))){$pixels=$r[0]*$r[1];Write-Host ('{0}x{1}: {2:N1}% dos pixels nativos' -f $r[0],$r[1],(100*$pixels/(1366*768)))}
 Write-Host 'DX9/DX11: use a API oferecida pelo jogo. Sombras baixas, MSAA desligado. Compare a mesma cena.'
}
function DirectX-Report {
 $file=Join-Path $root ('dxdiag-'+(Get-Date -Format yyyyMMdd-HHmmss)+'.txt')
 Start-Process -FilePath "$env:WINDIR\System32\dxdiag.exe" -ArgumentList ('/t "'+$file+'"') -Wait
 if(Test-Path $file){Write-Host "Relatorio: $file"}else{Write-Warning 'dxdiag nao gerou arquivo'}
}

function Compare-Profiles {
 $game=Read-Host 'Nome do jogo e resolucao'
 if(!$game){throw 'Informe o jogo'}
 $original=([regex]::Match((& powercfg /getactivescheme | Out-String),'[a-fA-F0-9]{8}(-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}')).Value
 if(!$original){throw 'Plano original nao identificado'}
 $temp=[guid]::NewGuid().ToString()
 $recovery=Join-Path $root 'benchmark-recovery.json'
 if(Test-Path $recovery){throw 'Recuperacao pendente: use opcao 12'}
 @{Original=$original;Temporary=$temp} | ConvertTo-Json | Set-Content $recovery -Encoding UTF8
 $file=Join-Path $root ('comparativo-'+(Get-Date -Format yyyyMMdd-HHmmss)+'.csv')
 try {
  PowerCfg /duplicatescheme $original $temp
  PowerCfg /changename $temp 'CHEFIM Benchmark temporario'
  PowerCfg /setacvalueindex $temp SUB_PROCESSOR PROCTHROTTLEMIN 5
  foreach($limit in @(100,99,85)){
   PowerCfg /setacvalueindex $temp SUB_PROCESSOR PROCTHROTTLEMAX $limit
   if($limit -eq 100){$boost=2}else{$boost=0}
   PowerCfg /setacvalueindex $temp SUB_PROCESSOR be337238-0d82-4146-a960-4f3749d470c7 $boost
   PowerCfg /setactive $temp
   Write-Host "Perfil $limit%. Na tomada, jogue a mesma cena por 120 segundos. Use contador FPS externo e ThrottleStop em monitoramento sem multiplicador forcado. Pare se atingir 90 C."
   Read-Host 'Pressione Enter ao terminar a rodada' | Out-Null
   $fps=Read-Host 'FPS medio medido (vazio se indisponivel)'
   $low=Read-Host '1% low medido (vazio se indisponivel)'
   $temperature=Read-Host 'Temperatura maxima CPU em C (vazio se indisponivel)'
   [pscustomobject]@{Game=$game;CpuLimit=$limit;FPS=$fps;Low1Percent=$low;CpuMaxC=$temperature;Time=(Get-Date -Format o)} | Export-Csv $file -Append -NoTypeInformation -Encoding UTF8
  }
 } finally { Restore-Benchmark }
 Write-Host "Comparativo: $file"
}
function Restore-Benchmark {
 $recovery=Join-Path $root 'benchmark-recovery.json'
 if(!(Test-Path $recovery)){Write-Host 'Nenhuma recuperacao pendente';return}
 $b=Get-Content $recovery -Raw | ConvertFrom-Json
 $a=[guid]::Parse($b.Original).ToString();$t=[guid]::Parse($b.Temporary).ToString()
 if($a -eq $t){throw 'Backup invalido'}
 PowerCfg /setactive $a
 if((& powercfg /list | Out-String) -match [regex]::Escape($t)){PowerCfg /delete $t}
 Remove-Item $recovery
}

function Turbo-Audit {
 $file=Join-Path $root ('turbo-audit-'+(Get-Date -Format yyyyMMdd-HHmmss)+'.txt')
 & { PowerCfg /getactivescheme; PowerCfg /query SCHEME_CURRENT SUB_PROCESSOR; Get-CimInstance Win32_Processor | Select Name,CurrentClockSpeed,MaxClockSpeed,LoadPercentage | Format-List; Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue | Select BatteryStatus,EstimatedChargeRemaining | Format-List } | Out-String -Width 180 | Tee-Object -FilePath $file | Write-Host
 Write-Host 'WMI pode mostrar clock nominal. Use ThrottleStop para FID, temperatura e PKG Power.'
}
function Thermal-Session {
 $name=Read-Host 'Jogo, resolucao e perfil'
 if(!$name){throw 'Informe o teste'}
 $file=Join-Path $root ('thermal-'+(Get-Date -Format yyyyMMdd-HHmmss)+'.csv')
 Write-Host 'Use ThrottleStop em monitoramento, sem forcar multiplicador. Mantenha BD PROCHOT ativo.'
 Write-Host 'Limpe os maximos (CLR), jogue por 2 minutos. Interrompa se chegar a 90 C.'
 Read-Host 'Enter apos encerrar o jogo ou interromper o teste' | Out-Null
 $vals=@{}
 foreach($field in @('FPS','CpuMHz','CpuMaxC','PackageMaxW','GpuMHz')){
  while($true){$raw=Read-Host "$field (vazio se indisponivel)";if(!$raw){$vals[$field]=$null;break};$n=0.0;if([double]::TryParse($raw.Replace(',','.'),[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$n) -and $n -ge 0 -and $n -lt 100000 -and ($field -ne 'CpuMaxC' -or ($n -ge 10 -and $n -le 110))){$vals[$field]=$n;break};Write-Warning 'Valor invalido'}
 }
 [pscustomobject]@{Test=$name;Time=(Get-Date -Format o);FPS=$vals.FPS;CpuMHz=$vals.CpuMHz;CpuMaxC=$vals.CpuMaxC;PackageMaxW=$vals.PackageMaxW;GpuMHz=$vals.GpuMHz;Source='Manual'} | Export-Csv $file -NoTypeInformation -Encoding UTF8
 if($null -ne $vals.CpuMaxC -and $vals.CpuMaxC -ge 90){Write-Warning 'Temperatura elevada. Nao repita o teste antes de revisar refrigeracao ou reduzir carga.'}
 Write-Host "Relatorio: $file"
}


function Compare-Resolution {
 $game=Read-Host 'Nome do jogo e API (DX9/DX11)'
 if(!$game){return}
 $file=Join-Path $root ('resolution-'+(Get-Date -Format yyyyMMdd-HHmmss)+'.csv')
 foreach($mode in @('1366x768','1280x720','960x540','800x450')){
  Write-Host "Configure $mode dentro do jogo, se disponivel. Mantenha a mesma cena, qualidade, perfil de energia e limite FPS. Jogue 120 segundos. Pare a 90 C."
  $answer=Read-Host 'Enter para registrar, P para pular, S para sair'
  if($answer -eq 'S'){break};if($answer -eq 'P'){continue}
  $values=@{}
  foreach($field in @('FPS','Low1Percent','CpuMaxC')){
   while($true){$raw=Read-Host "$field (vazio se indisponivel)";if(!$raw){$values[$field]=$null;break};$n=0.0;if([double]::TryParse($raw.Replace(',','.'),[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$n) -and $n -gt 0 -and $n -le 1000 -and ($field -ne 'CpuMaxC' -or ($n -ge 10 -and $n -le 110))){$values[$field]=$n;break};Write-Warning 'Valor invalido'}
  }
  [pscustomobject]@{Game=$game;Resolution=$mode;FPS=$values.FPS;Low1Percent=$values.Low1Percent;CpuMaxC=$values.CpuMaxC;Source='Manual'} | Export-Csv $file -Append -NoTypeInformation -Encoding UTF8
  if($values.CpuMaxC -ge 90){Write-Warning 'Teste interrompido por temperatura informada';break}
 }
 if(Test-Path $file){Write-Host "Relatorio: $file"}
}

do {
 Write-Host "`nCHEFIM HD4000 v1.6`n1 - Diagnostico`n2 - Perfil gamer`n3 - Restaurar perfil gamer`n4 - Abrir relatorios`n5 - Isolar variaveis Mesa globais (backup)`n6 - Restaurar variaveis Mesa`n9 - Monitor RAM e CPU (amostra)`n7 - Telemetria CSV durante jogo`n8 - Guia de resolucao DX9/DX11`n10 - Relatorio DirectX (dxdiag)`n11 - Benchmark comparativo (FPS manual)`n12 - Recuperar plano apos interrupcao`n13 - Auditoria Turbo e energia`n14 - Registro termico manual`n15 - Benchmark de resolucao`n0 - Sair" -ForegroundColor Cyan
 $choice=Read-Host 'Opcao'
 try {switch($choice){'1'{Report};'2'{Apply-Profile};'3'{Restore-State};'4'{Invoke-Item $root};'5'{Clear-MesaGlobal};'6'{Restore-MesaGlobal};'9'{Memory-Report};'7'{Measure-Session};'8'{Resolution-Guide};'10'{DirectX-Report};'11'{Compare-Profiles};'12'{Restore-Benchmark};'13'{Turbo-Audit};'14'{Thermal-Session};'15'{Compare-Resolution}}}catch{Write-Host $_ -ForegroundColor Red}
}while($choice -ne '0')
