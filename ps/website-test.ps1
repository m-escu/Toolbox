# HTTP status + response time
# Run by Toolbox via PsScript("website-test"). Variables injected before this line: $Url
$u = $Url
$sw = [System.Diagnostics.Stopwatch]::StartNew()
try {
  $r = Invoke-WebRequest -Uri $u -Method GET -UseBasicParsing -TimeoutSec 15
  $sw.Stop()
  Write-Host ("{0} -> HTTP {1} {2}  ({3:N0} ms)" -f $u, [int]$r.StatusCode, $r.StatusDescription, $sw.Elapsed.TotalMilliseconds)
} catch {
  $sw.Stop()
  $code = $null
  try { $code = [int]$_.Exception.Response.StatusCode } catch {}
  if ($code) { Write-Host ("{0} -> HTTP {1}  ({2:N0} ms)" -f $u, $code, $sw.Elapsed.TotalMilliseconds) }
  else { Write-Host ("{0} -> FAILED: {1}" -f $u, $_.Exception.Message) }
}
