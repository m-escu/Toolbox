# Uptime and disk space
# Run by Toolbox via PsScript("uptime-disk"). No variables.
$os = Get-CimInstance Win32_OperatingSystem
$up = (Get-Date) - $os.LastBootUpTime
Write-Host ("Uptime: {0}d {1:00}h {2:00}m" -f $up.Days, $up.Hours, $up.Minutes)
Write-Host ""
Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" | ForEach-Object { $free=[math]::Round($_.FreeSpace/1GB,1); $total=[math]::Round($_.Size/1GB,1); Write-Host ("{0}  {1} GB free of {2} GB" -f $_.DeviceID, $free, $total) }
