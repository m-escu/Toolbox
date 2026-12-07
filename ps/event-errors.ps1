# Recent System log errors
# Run by Toolbox via PsScript("event-errors"). No variables.
$ev = Get-WinEvent -FilterHashtable @{LogName="System"; Level=2} -MaxEvents 25 -ErrorAction SilentlyContinue
if ($ev) { $ev | Format-Table -AutoSize TimeCreated, ProviderName, Id, @{N="Message";E={($_.Message -split "`r?`n")[0]}} | Out-String -Width 250 }
else { Write-Host "No error events found." }
