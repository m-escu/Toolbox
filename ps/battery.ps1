# Battery status + report
# Run by Toolbox via PsScript("battery"). No variables.
$b = Get-CimInstance Win32_Battery
if (-not $b) { Write-Host "No battery detected (desktop PC?)."; exit }
$st = switch ([int]$b.BatteryStatus) { 1 {"Discharging"} 2 {"On AC power"} 3 {"Fully charged"} default {"code " + $b.BatteryStatus} }
Write-Host ("Charge:  {0}%" -f $b.EstimatedChargeRemaining)
Write-Host ("State:   {0}" -f $st)
if ($b.EstimatedRunTime -lt 70000000) { Write-Host ("Runtime: ~{0} min" -f $b.EstimatedRunTime) }
try {
  $d = (Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction Stop).DesignedCapacity
  $f = (Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction Stop).FullChargedCapacity
  if ($d -and $f) { Write-Host ("Health:  {0}% of design capacity ({1} / {2} mAh)" -f [math]::Round($f/$d*100), $f, $d) }
} catch {}
$rep = Join-Path $env:TEMP "toolbox_battery_report.html"
powercfg /batteryreport /output $rep | Out-Null
if (Test-Path $rep) { Write-Host ""; Write-Host ("Full report opened: " + $rep); Start-Process $rep }
