# Delete the contents of %TEMP% (skips toolbox_* and files in use)
# Run by Toolbox via PsScript("clean-temp"). No variables.
$temp = [System.IO.Path]::GetTempPath()
$before = 0; $after = 0
Get-ChildItem $temp -Recurse -Force -ErrorAction SilentlyContinue | ForEach-Object { $before += $_.Length }
$removed = 0; $skipped = 0
Get-ChildItem $temp -Force | Where-Object { $_.Name -notlike "toolbox_*" } | ForEach-Object {
    try { Remove-Item $_.FullName -Recurse -Force -ErrorAction Stop; $removed++ } catch { $skipped++ }
}
Get-ChildItem $temp -Recurse -Force -ErrorAction SilentlyContinue | ForEach-Object { $after += $_.Length }
$freed = [math]::Round(($before - $after)/1MB, 1)
Write-Host ("Removed: {0} item(s), skipped: {1} (in use / access denied)" -f $removed, $skipped)
Write-Host ("Freed: {0} MB" -f $freed)
