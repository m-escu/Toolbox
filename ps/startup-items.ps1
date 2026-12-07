# Startup programs
# Run by Toolbox via PsScript("startup-items"). No variables.
Write-Host "=== Startup folder items ==="
Get-CimInstance Win32_StartupCommand | Sort-Object Location, Name |
    Format-Table Name, Command, Location -AutoSize | Out-String -Width 240
Write-Host ""
Write-Host "=== Registry Run keys ==="
$roots = @(
  "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run",
  "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run",
  "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"
)
foreach ($r in $roots) {
  if (-not (Test-Path $r)) { continue }
  Write-Host ""
  Write-Host ("[" + $r + "]")
  $k = Get-ItemProperty $r
  foreach ($p in $k.PSObject.Properties) {
    if ($p.Name -notmatch "^PS") { Write-Host ("  " + $p.Name + "  =  " + $p.Value) }
  }
}
