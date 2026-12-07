# Windows activation status
# Run by Toolbox via PsScript("activation"). No variables.
$names = @{0="Unlicensed"; 1="Licensed"; 2="Out-of-box grace"; 3="Out-of-box grace (ext)"; 4="Non-genuine grace"; 5="Notification"; 6="Extended grace"}
$w = Get-CimInstance SoftwareLicensingProduct -Filter "ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f' AND PartialProductKey IS NOT NULL" -ErrorAction SilentlyContinue
if (-not $w) { Write-Host "Could not query the licensing service."; exit }
foreach ($x in $w) {
  Write-Host ("Edition: {0}" -f $x.Name)
  Write-Host ("Status:  {0}" -f $names[[int]$x.LicenseStatus])
  Write-Host ("Channel: {0}" -f $x.ProductKeyChannel)
}
