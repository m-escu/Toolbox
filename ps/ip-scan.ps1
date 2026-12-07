# Ping sweep of a /24
# Run by Toolbox via PsScript("ip-scan"). Variables injected before this line: $Subnet (first three octets)
$results = foreach ($i in 1..254) {
    $ip = "$subnet.$i"
    $p = New-Object System.Net.NetworkInformation.Ping
    @{ IP = $ip; Task = $p.SendPingAsync($ip, 600) }
}
Write-Host "Pinging $subnet.1-254, waiting for replies..." -ForegroundColor Cyan
$alive = @()
foreach ($r in $results) {
    try {
        if ($r.Task.Result.Status -eq "Success") {
            $hostName = ""
            try { $hostName = [System.Net.Dns]::GetHostEntry($r.IP).HostName } catch {}
            $line = $r.IP
            if ($hostName) { $line += "  $hostName" }
            Write-Host $line -ForegroundColor Green
            $alive += $line
        }
    } catch {}
}
Write-Host ""
Write-Host ("Done. {0} host(s) responded." -f $alive.Count) -ForegroundColor Cyan
Write-Host "Press any key to close..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
