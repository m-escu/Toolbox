# Wake-on-LAN magic packet (UDP broadcast, port 9)
# Run by Toolbox via PsScript("wake-on-lan"). Variables injected before this line: $Mac (AA:BB:CC:DD:EE:FF)
$mac = [byte[]]($Mac -split ":" | ForEach-Object { [Convert]::ToByte($_, 16) })
$bytes = [byte[]](@(0xFF) * 6 + @($mac) * 16)
$udp = New-Object System.Net.Sockets.UdpClient
$udp.Connect([System.Net.IPAddress]::Broadcast, 9)
[void]$udp.Send($bytes, $bytes.Length)
$udp.Close()
Write-Host ("Magic packet sent to " + $Mac)
Write-Host ""
Write-Host "Press any key to close."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
