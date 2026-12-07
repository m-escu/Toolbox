# Installed printers
# Run by Toolbox via PsScript("printers"). No variables.
$def = (Get-CimInstance Win32_Printer | Where-Object Default).Name
Get-Printer | Sort-Object Name | ForEach-Object {
  $tag = if ($_.Name -eq $def) { "  [default]" } else { "" }
  Write-Host ($_.Name + $tag)
}
