# Installed applications
# Run by Toolbox via PsScript("installed-apps"). No variables.
$paths = @(
  "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
  "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
  "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
)
$apps = Get-ItemProperty $paths -ErrorAction SilentlyContinue |
    Where-Object DisplayName | Sort-Object DisplayName |
    Select-Object DisplayName, DisplayVersion, Publisher, @{N="SizeMB";E={ if ($_.EstimatedSize) { [math]::Round($_.EstimatedSize/1024) } }}
$apps | Format-Table -AutoSize | Out-String -Width 200
Write-Host ""
Write-Host ("Total: {0} entr(ies)." -f ($apps | Measure-Object).Count)
