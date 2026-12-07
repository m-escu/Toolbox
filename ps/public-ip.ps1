# Public IP / ISP
# Run by Toolbox via PsScript("public-ip"). No variables.
try {
  $m = Invoke-RestMethod "https://ipinfo.io/json" -TimeoutSec 8
  Write-Host ("IP:      {0}" -f $m.ip)
  Write-Host ("ISP:     {0}" -f $m.org)
  Write-Host ("City:    {0}, {1}, {2}" -f $m.city, $m.region, $m.country)
} catch { Write-Host ("Lookup failed: " + $_.Exception.Message) }
