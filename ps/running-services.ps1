# Running services
# Run by Toolbox via PsScript("running-services"). No variables.
$s = Get-Service | Where-Object { $_.Status -eq "Running" } | Sort-Object DisplayName
$s | Format-Table Status, Name, DisplayName -AutoSize | Out-String -Width 160
Write-Host ""
Write-Host ("{0} running service(s) of {1} total." -f ($s | Measure-Object).Count, (Get-Service | Measure-Object).Count)
