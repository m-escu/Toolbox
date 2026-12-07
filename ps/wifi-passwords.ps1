# Saved Wi-Fi profiles and keys (needs admin)
# Run by Toolbox via PsScript("wifi-passwords"). No variables.
$names = @()
foreach ($l in (netsh wlan show profiles)) {
  if ($l -match "^\s{4,}.*\s:\s(.+?)\s*$") { $names += $Matches[1] }
}
$names = $names | Select-Object -Unique
if (-not $names) { Write-Host "No Wi-Fi profiles found."; exit }
foreach ($n in $names) {
  Write-Host ("PROFILE: " + $n)
  $detail = netsh wlan show profile name="$n" key=clear
  $key = ""
  foreach ($d in $detail) {
    if ($d -match "Key Content\s*:\s*(.+?)\s*$") { $key = $Matches[1] }
  }
  if ($key) { Write-Host ("  password: " + $key) }
  else { $detail | ForEach-Object { Write-Host ("  " + $_) } }
  Write-Host ""
}
