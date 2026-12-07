# Internet speed test
# Run by Toolbox via PsScript("speed-test"). No variables.
$ProgressPreference = "SilentlyContinue"
$ua = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Toolbox/1.0"
Write-Host "=== Internet Speed Test ===" -ForegroundColor Cyan
try {
  $meta = Invoke-RestMethod "https://ipinfo.io/json" -TimeoutSec 8
  Write-Host ("ISP:      {0}" -f $meta.org)
  Write-Host ("Your IP:  {0}" -f $meta.ip)
} catch { Write-Host $_.Exception.Message }

Write-Host "
Latency (ping 1.1.1.1)..." -ForegroundColor Cyan
try {
  $p = Test-Connection 1.1.1.1 -Count 4 -ErrorAction Stop
  $avg = ($p | Measure-Object -Property ResponseTime -Average).Average
  Write-Host ("  avg {0:N0} ms over 4 pings" -f $avg)
} catch { Write-Host "  ping failed" -ForegroundColor DarkYellow }

$wc = New-Object System.Net.WebClient
$wc.Headers.Add("User-Agent", $ua)
function Test-Download([long]$bytes, [long]$mirrorBytes, [string]$cfUrl, [string]$mirrorUrl) {
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  try { $null = $wc.DownloadData($cfUrl); return @{ Secs = $sw.Elapsed.TotalSeconds; Src = "Cloudflare"; Bytes = $bytes } }
  catch {
    try {
      $sw.Restart()
      $null = $wc.DownloadData($mirrorUrl)
      return @{ Secs = $sw.Elapsed.TotalSeconds; Src = "OVH mirror"; Bytes = $mirrorBytes }
    } catch { return $null }
  }
}

Write-Host "
Download probe..." -ForegroundColor Cyan
$probe = Test-Download 5000000 10000000 "https://speed.cloudflare.com/__down?bytes=5000000" "https://proof.ovh.net/files/10Mb.dat"
if (-not $probe) { Write-Host "  download failed on all mirrors" -ForegroundColor DarkYellow }
else {
  $mbps = $probe.Bytes*8/1000000/$probe.Secs
  Write-Host ("  probe: {0:N0} Mbps" -f $mbps)
  # OVH mirror only has 1/10/100 Mb files - snap the tier
  $dlBytes = if ($mbps -ge 30) { 100000000 } elseif ($mbps -ge 8) { 10000000 } else { 1000000 }
  Write-Host ("Download test ({0:N0} MB)..." -f ($dlBytes/1000000)) -ForegroundColor Cyan
  $r = Test-Download $dlBytes $dlBytes ("https://speed.cloudflare.com/__down?bytes=" + $dlBytes) ("https://proof.ovh.net/files/" + ($dlBytes/1000000) + "Mb.dat")
  if ($r) { Write-Host ("  {0:N0} Mbps  ({1:N1} s, {2})" -f ($r.Bytes*8/1000000/$r.Secs), $r.Secs, $r.Src) -ForegroundColor Green }
  else { Write-Host "  full download failed" -ForegroundColor DarkYellow }
}

function Test-Upload([long]$bytes) {
  $data = New-Object byte[] $bytes
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  try { $null = $wc.UploadData("https://speed.cloudflare.com/__up", "POST", $data); return @{ Secs = $sw.Elapsed.TotalSeconds; Src = "Cloudflare" } }
  catch {
    try {
      $sw.Restart()
      $null = Invoke-WebRequest -Uri "https://httpbin.org/post" -Method Post -Body $data -UserAgent $ua -TimeoutSec 90
      return @{ Secs = $sw.Elapsed.TotalSeconds; Src = "httpbin" }
    } catch { Write-Host ("  upload error: " + $_.Exception.Message) -ForegroundColor DarkRed; return $null }
  }
}
Write-Host "
Upload probe (2 MB)..." -ForegroundColor Cyan
$up = Test-Upload 2000000
if (-not $up) { Write-Host "  upload failed on all endpoints" -ForegroundColor DarkYellow }
else {
  Write-Host ("  probe: {0:N0} Mbps" -f (2000000*8/1000000/$up.Secs))
  $upBytes = if ($up.Secs -le 2) { 25000000 } elseif ($up.Secs -le 6) { 10000000 } else { 4000000 }
  Write-Host ("Upload test ({0:N0} MB)..." -f ($upBytes/1000000)) -ForegroundColor Cyan
  $r = Test-Upload $upBytes
  if ($r) { Write-Host ("  {0:N0} Mbps  ({1:N1} s, {2})" -f ($upBytes*8/1000000/$r.Secs), $r.Secs, $r.Src) -ForegroundColor Green }
  else { Write-Host "  full upload failed" -ForegroundColor DarkYellow }
}

Write-Host "
Done." -ForegroundColor Cyan
