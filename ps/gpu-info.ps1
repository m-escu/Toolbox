# Display and GPU info
# Run by Toolbox via PsScript("gpu-info"). No variables.
Get-CimInstance Win32_VideoController | ForEach-Object {
  Write-Host ("GPU: {0}" -f $_.Name)
  Write-Host ("  Driver:     {0}  ({1:yyyy-MM-dd})" -f $_.DriverVersion, $_.DriverDate)
  Write-Host ("  Resolution: {0} x {1} @ {2} Hz" -f $_.CurrentHorizontalResolution, $_.CurrentVerticalResolution, $_.CurrentRefreshRate)
  Write-Host ""
}
Write-Host "Monitors:"
try {
  Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorID -ErrorAction Stop | ForEach-Object {
    $name = (($_.UserFriendlyName  | Where-Object { $_ -ne 0 } | ForEach-Object { [char]$_ }) -join "")
    $mfr  = (($_.ManufacturerName | Where-Object { $_ -ne 0 } | ForEach-Object { [char]$_ }) -join "")
    Write-Host ("  " + $mfr + " " + $name)
  }
} catch { Write-Host "  (monitor info not available)" }
