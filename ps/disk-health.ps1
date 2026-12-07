# Disk health (SMART-style)
# Run by Toolbox via PsScript("disk-health"). No variables.
Get-PhysicalDisk | ForEach-Object {
  Write-Host ("Disk:    {0}  ({1:N0} GB, {2}, {3})" -f $_.FriendlyName, ($_.Size/1GB), $_.MediaType, $_.BusType)
  Write-Host ("Health:  {0}   Operational: {1}" -f $_.HealthStatus, ($_.OperationalStatus -join ", "))
  try {
    $rc = $_ | Get-StorageReliabilityCounter -ErrorAction Stop
    if ($rc.Temperature)  { Write-Host ("Temp:    {0} C" -f $rc.Temperature) }
    if ($rc.Wear)         { Write-Host ("Wear:    {0}%" -f $rc.Wear) }
    if ($rc.PowerOnHours) { Write-Host ("PowerOn: {0} h" -f $rc.PowerOnHours) }
    if ($rc.ReadErrorsTotal -or $rc.WriteErrorsTotal) { Write-Host ("Errors:  read {0} / write {1}" -f $rc.ReadErrorsTotal, $rc.WriteErrorsTotal) }
  } catch { Write-Host "         (reliability counters need admin rights)" }
  Write-Host ""
}
