# TCP port check
# Run by Toolbox via PsScript("port-check"). Variables injected before this line: $Targets = @("host:port", ...)
function Test-Port([string]$h, [int]$p) {
  try { $ip = [System.Net.Dns]::GetHostAddresses($h) | Select-Object -First 1 }
  catch { Write-Host ("{0}:{1} - DNS lookup failed" -f $h, $p) -ForegroundColor Red; return }
  $tcp = New-Object System.Net.Sockets.TcpClient($ip.AddressFamily)
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  try {
    if ($tcp.ConnectAsync($ip, $p).Wait(3000)) { $s = "OPEN (" + $sw.ElapsedMilliseconds + " ms)"; $c = "Green" }
    else { $s = "FILTERED (no reply within 3 s)"; $c = "DarkYellow" }
  } catch { $s = "CLOSED - " + $_.Exception.GetBaseException().Message; $c = "Red" }
  $tcp.Close()
  Write-Host ("{0}:{1} - {2}" -f $h, $p, $s) -ForegroundColor $c
}
foreach ($t in $Targets) {
  $h, $p = $t -split ":"
  Test-Port $h ([int]$p)
}
Write-Host ""; Write-Host "Done. Press any key to close."; $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
