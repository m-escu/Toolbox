# Windows hotfix history
# Run by Toolbox via PsScript("update-history"). No variables.
$hf = Get-HotFix | Sort-Object InstalledOn -Descending
$hf | Format-Table HotFixID, Description, InstalledOn -AutoSize | Out-String -Width 100
Write-Host ""
Write-Host ("{0} update(s) on record." -f ($hf | Measure-Object).Count)
