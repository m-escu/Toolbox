# Trim the working set of running processes (needs admin)
# Run by Toolbox via PsScript("reduce-working-set"). No variables.
$sig = '[DllImport("psapi.dll")] public static extern int EmptyWorkingSet(IntPtr h);'
$psapi = Add-Type -MemberDefinition $sig -Name PSAPI -Namespace Win32 -PassThru
# CIM, not Get-Counter: counter names are localized and fail off en-US. KB / 1MB = GB.
$getAvail = { [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 2) }
$before = & $getAvail
$trimmed = 0; $skipped = 0
Get-Process | Where-Object { $_.WorkingSet64 -gt 20MB } | ForEach-Object {
    try { if ($psapi::EmptyWorkingSet($_.Handle)) { $trimmed++ } else { $skipped++ } } catch { $skipped++ }
}
Start-Sleep -Seconds 1
$after = & $getAvail
Write-Host ("Trimmed: {0} process(es), skipped: {1} (access denied)" -f $trimmed, $skipped)
Write-Host ("Free RAM: {0} GB -> {1} GB  ({2:+0.00;-0.00} GB)" -f $before, $after, ($after - $before))
