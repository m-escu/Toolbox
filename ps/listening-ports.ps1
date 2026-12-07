# Listening TCP ports + owning process
# Run by Toolbox via PsScript("listening-ports"). No variables.
$rows = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | ForEach-Object {
  $p = Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue
  [PSCustomObject]@{ Port = $_.LocalPort; Address = $_.LocalAddress; PID = $_.OwningProcess;
                   Process = $(if ($p) { $p.ProcessName } else { "?" }) }
}
$rows | Sort-Object Port, Address | Format-Table -AutoSize | Out-String -Width 120
Write-Host ""
Write-Host "Tip: system services may show as ? unless Toolbox runs as admin."
