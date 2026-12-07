# Local IPv4 addresses (no loopback / link-local)
# Run by Toolbox via PsScript("local-ips"). No variables.
Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.IPAddress -notlike "169.*" -and $_.IPAddress -ne "127.0.0.1"} | Select-Object -ExpandProperty IPAddress
