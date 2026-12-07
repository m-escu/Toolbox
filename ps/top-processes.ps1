# Top processes by memory / CPU
# Run by Toolbox via PsScript("top-processes"). No variables.
Write-Host "=== Top 15 by memory ==="
Get-Process | Sort-Object WS -Descending | Select-Object -First 15 | ForEach-Object {
  Write-Host ("{0,-32} {1,9:N1} MB" -f $_.ProcessName, ($_.WS/1MB))
}
Write-Host ""
Write-Host "=== Top 10 by CPU time ==="
Get-Process | Where-Object { $_.CPU } | Sort-Object CPU -Descending | Select-Object -First 10 | ForEach-Object {
  Write-Host ("{0,-32} {1,10:N1} s" -f $_.ProcessName, $_.CPU)
}
