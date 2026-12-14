$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
$dir=Join-Path $PSScriptRoot 'driver-diagnostics'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$file=Join-Path $dir ('thermal-'+(Get-Date -Format yyyyMMdd-HHmmss-fff)+'.csv')
function Read-CimSafe($ns,$class) { try { Get-CimInstance -Namespace $ns -ClassName $class -ErrorAction Stop } catch { } }
Write-Host 'CHEFIM Thermal 3.4.6 - somente leitura. Ctrl+C para parar. N/D = sensor indisponivel.'
Write-Host 'Temperatura ACPI nao equivale a temperatura dos nucleos. Use ThrottleStop para vigiar CPU; interrompa a 90 C.'
Write-Host "CSV: $file"
while ($true) {
 $cpu=@(Read-CimSafe 'root/cimv2' 'Win32_PerfFormattedData_Counters_ProcessorInformation' | Where-Object Name -eq '_Total') | Select-Object -First 1
 $zones=@(Read-CimSafe 'root/wmi' 'MSAcpi_ThermalZoneTemperature' | Where-Object { $_.CurrentTemperature -gt 0 })
 $temps=@($zones | ForEach-Object { '{0}={1:F1}' -f $_.InstanceName,($_.CurrentTemperature/10.0-273.15) })
 $row=[pscustomobject]@{timestamp=(Get-Date).ToString('o');cpu_frequency_reported_mhz=$cpu.ProcessorFrequency;cpu_performance_percent=$cpu.PercentProcessorPerformance;cpu_utility_percent=$cpu.PercentProcessorUtility;acpi_zones_c=($temps -join ';');cpu_core_temp_c=$null;gpu_clock_mhz=$null;package_watts=$null;thermal_throttling=$null}
 $row | Export-Csv -LiteralPath $file -Append -NoTypeInformation -Encoding UTF8
 Write-Host ('{0} CPU MHz: {1} | ACPI: {2}' -f (Get-Date -Format HH:mm:ss),$(if($cpu.ProcessorFrequency){$cpu.ProcessorFrequency}else{'N/D'}),$(if($temps.Count){$temps -join ';'}else{'N/D'}))
 Start-Sleep -Seconds 5
}
