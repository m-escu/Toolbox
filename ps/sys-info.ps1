# System summary
# Run by Toolbox via PsScript("sys-info"). No variables.
$os = Get-CimInstance Win32_OperatingSystem
$cs = Get-CimInstance Win32_ComputerSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$bios = Get-CimInstance Win32_BIOS
Write-Host ("OS:       {0} ({1})" -f $os.Caption, $os.OSArchitecture)
Write-Host ("Version:  {0}  build {1}" -f $os.Version, $os.BuildNumber)
Write-Host ("PC:       {0} {1}" -f $cs.Manufacturer, $cs.Model)
Write-Host ("CPU:      {0}  ({1} cores / {2} threads)" -f $cpu.Name.Trim(), $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors)
Write-Host ("RAM:      {0:N1} GB total, {1:N1} GB free" -f ($cs.TotalPhysicalMemory/1GB), ($os.FreePhysicalMemory*1KB/1GB))
Write-Host ("BIOS:     {0}  ({1})" -f $bios.SMBIOSBIOSVersion, $bios.Manufacturer)
Get-CimInstance Win32_VideoController | ForEach-Object { Write-Host ("GPU:      {0}  (driver {1})" -f $_.Name, $_.DriverVersion) }
$up = (Get-Date) - $os.LastBootUpTime
Write-Host ("Uptime:   {0}d {1:00}h {2:00}m" -f $up.Days, $up.Hours, $up.Minutes)
