# DNS client cache
# Run by Toolbox via PsScript("dns-cache"). No variables.
$c = Get-DnsClientCache -ErrorAction SilentlyContinue
if (-not $c) { Write-Host "DNS cache is empty."; exit }
$c | Sort-Object Entry | Select-Object Entry, Data, Type, TimeToLive |
    Format-Table -AutoSize | Out-String -Width 160
Write-Host ""
Write-Host ("{0} entrie(s) in the DNS cache." -f ($c | Measure-Object).Count)
