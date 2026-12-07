# Remove static IPv4 config and enable DHCP (needs admin)
# Run by Toolbox via PsScript("set-dhcp"). Variables injected before this line: $Adapter
$a = $Adapter
Remove-NetIPAddress -InterfaceAlias $a -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
Remove-NetRoute -InterfaceAlias $a -DestinationPrefix 0.0.0.0/0 -Confirm:$false -ErrorAction SilentlyContinue
Set-NetIPInterface -InterfaceAlias $a -AddressFamily IPv4 -Dhcp Enabled
Set-DnsClientServerAddress -InterfaceAlias $a -ResetServerAddresses
