# SMB shares of this PC
# Run by Toolbox via PsScript("smb-shares"). No variables.
$s = Get-SmbShare -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne "IPC$" }
if (-not $s) {
  Write-Host "No shared folders found (or access denied - run Toolbox as admin)."
  exit
}
$s | Select-Object Name, Path, Description | Format-Table -AutoSize | Out-String -Width 200
