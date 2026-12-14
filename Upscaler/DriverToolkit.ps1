$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$dir = Join-Path $PSScriptRoot 'driver-diagnostics'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
function Report {
 $file = Join-Path $dir ('driver-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.txt')
 & {
 'CHEFIM Driver Toolkit 3.4.5 - read-only report'
 Get-Date
 Get-CimInstance Win32_OperatingSystem | Select Caption,Version,BuildNumber | Format-List
 Get-CimInstance Win32_Processor | Select Name,NumberOfCores,NumberOfLogicalProcessors,MaxClockSpeed | Format-List
 Get-CimInstance Win32_ComputerSystem | Select Manufacturer,Model,TotalPhysicalMemory | Format-List
 Get-CimInstance Win32_VideoController | Select Name,DriverVersion,DriverDate,PNPDeviceID,AdapterRAM,CurrentHorizontalResolution,CurrentVerticalResolution | Format-List
 Get-CimInstance Win32_PnPSignedDriver -Filter "DeviceClass='DISPLAY'" | Select DeviceName,DriverVersion,InfName,IsSigned,DriverProviderName | Format-List
 powercfg /getactivescheme
 powercfg /query SCHEME_CURRENT SUB_PROCESSOR
 } | Out-File -LiteralPath $file -Encoding utf8 -Width 200
 Write-Host "Relatorio: $file"
}
function Backup {
 $inf = @(Get-CimInstance Win32_PnPSignedDriver -Filter "DeviceClass='DISPLAY'" | Where-Object { $_.DeviceID -match 'VEN_8086&DEV_0166' -and $_.InfName -match '^oem\d+\.inf$' } | Select-Object -ExpandProperty InfName -Unique)
 if (!$inf.Count) { throw 'Pacote OEM Intel HD 4000 nao encontrado.' }
 $dest = Join-Path $dir ('backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
 New-Item -ItemType Directory -Path $dest | Out-Null
 foreach ($i in $inf) { pnputil /export-driver $i $dest; if ($LASTEXITCODE -ne 0) { throw "Falha ao exportar $i (codigo $LASTEXITCODE)." } }
 Write-Host "Backup exportado: $dest. Nenhum driver foi instalado."
}

function FindGpu {
 $gpu=@(Get-CimInstance Win32_VideoController | Where-Object { $_.PNPDeviceID -match 'PCI\\VEN_8086&DEV_0166' })
 if ($gpu.Count -ne 1) { throw 'HD4000 ativa nao identificada de forma unica.' }
 $dev='HKLM\SYSTEM\CurrentControlSet\Enum\'+$gpu[0].PNPDeviceID
 $line=@(& reg.exe query $dev /v Driver)
 if ($LASTEXITCODE -ne 0) { throw 'Falha ao consultar vinculo do dispositivo.' }
 $m=[regex]::Match(($line -join "`n"),'(?im)^\s*Driver\s+REG_SZ\s+(\{4d36e968-e325-11ce-bfc1-08002be10318\}\\\d{4})\s*$')
 if (!$m.Success) { throw 'Vinculo de classe nao reconhecido.' }
 $key='HKLM\SYSTEM\CurrentControlSet\Control\Class\'+$m.Groups[1].Value
 $v=@(& reg.exe query $key /v MatchingDeviceId)
 if ($LASTEXITCODE -ne 0 -or ($v -join ' ') -notmatch 'VEN_8086&DEV_0166') { throw 'Identidade da chave nao confirmada.' }
 return $key
}
function AuditGpu {
 $key=FindGpu
 $stamp=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
 $file=Join-Path $dir "gpu-policy-$stamp.txt"
 # Read the complete key once; absent optional values are not native errors.
 $raw=@(& reg.exe query $key)
 if ($LASTEXITCODE -ne 0) { throw "Falha ao ler $key" }
 $names=@('DriverVersion','MatchingDeviceId','PowerAcPolicy','PowerDcPolicy','PowerDpstAggressivenessLevel','PowerGpsAggressivenessLevel','PowerPersistence','FeatureTestControl','TurboAcPolicy','TurboDcPolicy','DisableT3Optimization','IncreaseFixedSegment')
 $rows=@(foreach ($name in $names) {
  $match=@($raw | Where-Object { $_ -match ('^\s*'+[regex]::Escape($name)+'\s+REG_') })
  if ($match.Count) { $match } else { "$name : ausente" }
 })
 @('CHEFIM 3.4.5 - auditoria somente leitura',$key)+$rows | Out-File -LiteralPath $file -Encoding utf8 -Width 240
 Write-Host "Relatorio: $file"
 $backup=Join-Path $dir "gpu-registry-$stamp.reg"
 & reg.exe export $key $backup /y
 if ($LASTEXITCODE -ne 0) { Write-Warning 'Exportacao falhou. Relatorio preservado.'; return }
 Write-Host "Backup: $backup. Nenhum valor alterado."
}
function SafePlan {
 $oldText=(& powercfg /getactivescheme | Out-String); $old=[regex]::Match($oldText,'[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}').Value
 if (!$old) { throw 'Plano atual nao identificado.' }
 Write-Host 'Cria uma copia do plano atual, altera somente minimo CPU na tomada para 5%. Maximo e resfriamento permanecem iguais. Nao garante ganho de FPS.'
 if ((Read-Host 'Digite SIM para aplicar') -cne 'SIM') { return }
 $new=[guid]::NewGuid().ToString(); $state=Join-Path $dir "power-plan-$new.json"
 @{Original=$old;Chefim=$new} | ConvertTo-Json | Set-Content -LiteralPath $state -Encoding UTF8
 try {
 & powercfg /duplicatescheme $old $new; if ($LASTEXITCODE) { throw 'Falha ao copiar plano.' }
 & powercfg /changename $new 'CHEFIM - CPU dinamica'; if ($LASTEXITCODE) { throw 'Falha ao nomear plano.' }
 & powercfg /setacvalueindex $new SUB_PROCESSOR PROCTHROTTLEMIN 5; if ($LASTEXITCODE) { throw 'Falha ao configurar plano.' }
 & powercfg /setactive $new; if ($LASTEXITCODE) { throw 'Falha ao ativar plano.' }
 } catch { & powercfg /setactive $old; throw }
 Write-Host "Plano aplicado. Backup: $state"
}
function RestorePlan {
 $items=@(Get-ChildItem -LiteralPath $dir -Filter 'power-plan-*.json' | Sort-Object LastWriteTime -Descending)
 if (!$items.Count) { throw 'Nenhum plano CHEFIM registrado.' }
 $s=Get-Content -LiteralPath $items[0].FullName -Raw | ConvertFrom-Json
 $original=[guid]::Parse($s.Original).ToString()
 Write-Host "Reativar plano anterior: $original"
 if ((Read-Host 'Digite SIM para restaurar') -cne 'SIM') { return }
 & powercfg /setactive $original; if ($LASTEXITCODE) { throw 'Falha ao restaurar plano.' }
 Write-Host 'Plano anterior reativado. Copia CHEFIM mantida.'
}

function GpuExperiment([bool]$restore) {
 $log=Join-Path $dir ('gpu-experiment-'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff')+'.txt')
 Start-Transcript -Path $log | Out-Null
 try {
 $admin=([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
 Write-Host "Administrador: $admin; Restauracao: $restore"
 if (!$admin) { throw 'Execute como administrador.' }

 $key=FindGpu
 $raw=@(& reg.exe query $key)
 if ($LASTEXITCODE -ne 0) { throw 'Falha na leitura.' }
 if (($raw -join "`n") -notmatch '(?im)^\s*DriverVersion\s+REG_SZ\s+10\.18\.10\.5161\s*$') { throw 'Versao do driver diferente da validada.' }
 $m=[regex]::Match(($raw -join "`n"),'(?im)^\s*PowerGpsAggressivenessLevel\s+REG_DWORD\s+0x([0-9a-f]+)\s*$')
 if (!$m.Success) { throw 'Parametro ausente ou tipo incorreto.' }
 $current=[Convert]::ToInt32($m.Groups[1].Value,16)
 $state=Join-Path $dir 'gpu-experiment.json'
 if ($restore) {
  if (!(Test-Path -LiteralPath $state)) { throw 'Backup individual nao encontrado.' }
  $s=Get-Content -LiteralPath $state -Raw | ConvertFrom-Json
  if ($s.Key -ne $key -or $s.Original -ne 1 -or $s.Experimental -ne 2) { throw 'Backup incompativel.' }
  if ($current -eq 1) { Write-Host 'Valor original ja ativo.'; return }
  if ($current -ne 2) { throw 'Valor mudou externamente; restauracao automatica cancelada.' }
  $target=1
 } else {
  if ($current -ne 1) { throw 'Valor original esperado (1) nao encontrado. Nenhuma alteracao.' }
  $target=2
 }
 Write-Host "Experimento GPU: $current -> $target. Efeito desconhecido; pode piorar desempenho ou estabilidade. Reinicie apos a alteracao."
 if ((Read-Host 'Digite SIM para confirmar').Trim() -ine 'SIM') { Write-Host 'Confirmacao recusada; nenhuma escrita.'; return }
 Write-Host 'Confirmacao aceita.'
 $subkey=$key.Substring(5)
 $handle=[Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($subkey,$true)
 if ($null -eq $handle) { throw 'Chave indisponivel para escrita.' }
 $handle.Close()
 Write-Host 'Abertura para escrita: OK.'
 if (!$restore) {
  $backup=Join-Path $dir ('gpu-before-'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff')+'.reg')
  & reg.exe export $key $backup /y
  if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $backup)) { throw 'Backup falhou. Cancelado.' }
  @{Key=$key;Original=1;Experimental=2;Backup=$backup} | ConvertTo-Json | Set-Content -LiteralPath $state -Encoding UTF8
 }
 Write-Host "Chave: $key; Antes: $current; Alvo: $target"
 & reg.exe add $key /v PowerGpsAggressivenessLevel /t REG_DWORD /d $target /f
 Write-Host "Codigo reg add: $LASTEXITCODE"
 if ($LASTEXITCODE -ne 0) { throw 'Escrita falhou. Nao altere permissoes.' }
 $check=@(& reg.exe query $key /v PowerGpsAggressivenessLevel)
 Write-Host "Codigo consulta: $LASTEXITCODE"
 $check | ForEach-Object { Write-Host $_ }
 if ($LASTEXITCODE -ne 0 -or ($check -join "`n") -notmatch ('(?im)^\s*PowerGpsAggressivenessLevel\s+REG_DWORD\s+0x'+$target+'\s*$')) { throw 'Verificacao falhou. Consulte opcao 4 e restaure pela opcao 8.' }
 Write-Host 'Valor confirmado no registro. Reinicie o Windows. Efeito no driver ainda nao comprovado.'
 } catch { Write-Host ('ERRO: '+$_.ToString()); Write-Host $_.ScriptStackTrace; throw } finally { Stop-Transcript | Out-Null; Write-Host "Log: $log" }
}

while ($true) {
 Write-Host "`nCHEFIM Driver Toolkit 3.4.5`n1 - Diagnostico somente leitura`n2 - Exportar driver Intel atual (pode exigir administrador)`n3 - Abrir pasta de diagnostico`n4 - Auditar energia GPU e exportar registro`n5 - Testar plano CPU dinamica (opcional)`n6 - Restaurar plano anterior`n7 - Testar energia GPU (experimental)`n8 - Restaurar energia GPU`n0 - Sair"
 try { switch (Read-Host 'Opcao') { '1' { Report } '2' { Backup } '3' { Invoke-Item -LiteralPath $dir } '4' { AuditGpu } '5' { SafePlan } '6' { RestorePlan } '7' { GpuExperiment $false } '8' { GpuExperiment $true } '0' { return } default { Write-Host 'Opcao invalida' } } } catch { Write-Warning $_.Exception.Message }
}
