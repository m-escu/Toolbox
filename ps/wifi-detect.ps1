# Detect the Wi-Fi adapter
# Run by Toolbox via PsScript("wifi-detect"). No variables.
# First physical 802.11 adapter (NdisPhysicalMedium 9) -> "Name|Status"
$a = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.NdisPhysicalMedium -eq 9 } | Select-Object -First 1
if ($a) { $a.Name + [char]124 + $a.Status }
