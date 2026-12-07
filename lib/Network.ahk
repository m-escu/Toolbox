; ============================================================
; NETWORKING COMMANDS
; ============================================================

; --- Ping ---
NetPing() {
    if (addr := AskAddress("Enter address to ping:", "Ping")) != ""
        Run('cmd /k ping -t "' addr '"')
}

; --- Traceroute ---
NetTraceroute() {
    if (addr := AskAddress("Enter address to traceroute:", "Traceroute")) != ""
        Run('cmd /k tracert "' addr '"')
}

; --- NS Lookup ---
NetNslookup() {
    if (addr := AskAddress("Enter domain or address:", "NS Lookup")) != ""
        Run('cmd /k nslookup "' addr '"')
}

; --- Flush DNS ---
NetFlushDns() {
    if !RequireAdmin("Flush DNS")
        return
    Run('cmd /k ipconfig /flushdns')
}

; --- IP Config ---
NetIpConfig() {
    Run('cmd /k ipconfig /all')
}

; --- List network adapters ---
NetListAdapters() {
    output := RunCapture("netsh interface show interface")
    if Trim(output) != ""
        ShowText("Network Adapters", output)
    else
        Run('cmd /k netsh interface show interface')
}

; --- Set static IP (popup menu: saved profiles first, then adapters) ---
NetSetStatic() {
    if !RequireAdmin("Set static IP on adapter...")
        return
    profiles := LoadIpProfiles()
    if profiles.Length > 0 {
        items := []
        for i, p in profiles
            items.Push("[" i "] " p.adapter " — " p.ip "/" p.mask (p.gw != "" ? " GW:" p.gw : "") (p.dns != "" ? " DNS:" p.dns : ""))
        items.Push("Manual configuration...")
        ShowPickMenu(items, (choice) => HandleStaticPick(choice, profiles))
    } else {
        PickAdapterThenManual()
    }
}

HandleStaticPick(choice, profiles) {
    if choice = "Manual configuration..."
        return PickAdapterThenManual()
    if RegExMatch(choice, "^\[(\d+)\]", &m) {
        idx := Integer(m[1])
        if idx >= 1 && idx <= profiles.Length {
            p := profiles[idx]
            ApplyStaticIp(p.adapter, p.ip, p.mask, p.gw, p.dns)
        }
    }
}

PickAdapterThenManual() {
    adapters := GetAdapters()
    if adapters.Length == 0 {
        MsgBox("Could not list network adapters.", "Error", 48)
        return
    }
    ShowPickMenu(adapters, (adapter) => ManualStaticForAdapter(adapter))
}

ManualStaticForAdapter(chosenAdapter) {
    ipInput := TbInputBox("Adapter: " chosenAdapter "`n`nEnter IP Address (comma-separated for multiple):", "Set Static IP — Address", "w450 h180")
    if ipInput.Result != "OK" || ipInput.Value = ""
        return
    ipAddr := ipInput.Value

    maskInput := TbInputBox("Enter Subnet Mask:", "Set Static IP — Mask", "w400 h160", "255.255.255.0")
    if maskInput.Result != "OK" || maskInput.Value = ""
        return

    ; GW/DNS optional — leave blank to skip
    gw := ""
    gwInput := TbInputBox("Gateway (optional — leave blank to skip):", "Set Static IP — Gateway", "w400 h150")
    if gwInput.Result != "OK"
        return
    gw := Trim(gwInput.Value)

    dns := ""
    dnsInput := TbInputBox("DNS (optional — leave blank to skip):", "Set Static IP — DNS", "w400 h150")
    if dnsInput.Result != "OK"
        return
    dns := Trim(dnsInput.Value)

    ApplyStaticIp(chosenAdapter, ipAddr, maskInput.Value, gw, dns)
}

; Actually apply the static IP(s) and save profile
ApplyStaticIp(adapter, ip, mask, gw, dns) {
    ; Everything below lands on an elevated netsh command line: validate first
    ; (saved profiles come from the INI, which anyone can edit).
    v := ValidateStaticIp(ip, mask, gw, dns)
    if !v.ok {
        MsgBox(v.error, "Set Static IP", 48)
        return
    }
    if RegExMatch(adapter, '["%]') {
        MsgBox("Adapter name '" adapter "' contains a character that can't be passed safely to netsh.", "Set Static IP", 48)
        return
    }
    ips := v.ips, mask := v.mask, gw := v.gw
    ip := StrJoin(ips, ","), dns := StrJoin(v.dns, ",")
    output := ""
    rc := 0
    addrFailed := false

    ; First IP: use "set address" (sets/replaces primary). netsh prints
    ; nothing on success and exits 1 on failure.
    cmd := 'netsh interface ip set address "' adapter '" static ' ips[1] ' ' mask
    if gw != ""
        cmd .= ' ' gw
    output .= RunCapture(cmd, &rc) "`n"
    addrFailed := rc != 0

    ; Additional IPs: use "add address" (secondary IPs on same interface)
    loop ips.Length - 1 {
        output .= RunCapture('netsh interface ip add address "' adapter '" ' ips[A_Index + 1] ' ' mask, &rc) "`n"
        if rc != 0
            addrFailed := true
    }

    ; DNS failures are reported separately: netsh also exits 1 when it merely
    ; can't reach the new server ("configured DNS server is incorrect"),
    ; although the setting was applied. netsh takes ONE server per "set dns";
    ; the others are appended with "add dns ... index=N".
    dnsFailed := false
    if v.dns.Length > 0 {
        output .= RunCapture('netsh interface ip set dns "' adapter '" static ' v.dns[1], &rc) "`n"
        dnsFailed := rc != 0
        loop v.dns.Length - 1 {
            output .= RunCapture('netsh interface ip add dns "' adapter '" ' v.dns[A_Index + 1] ' index=' (A_Index + 1), &rc) "`n"
            if rc != 0
                dnsFailed := true
        }
    }

    ; Only remember profiles that actually applied
    if !addrFailed
        try AddIpProfile(adapter, ip, mask, gw, dns)

    msg := "Adapter: " adapter "`nIP(s): " ip "`nMask: " mask
    if gw != ""
        msg .= "`nGW: " gw
    if dns != ""
        msg .= "`nDNS: " dns
    if Trim(output, " `t`r`n") != ""
        msg .= "`n`nnetsh output:`n" Trim(output, " `t`r`n")
    if addrFailed
        MsgBox(msg "`n`n(Not saved as a profile.)", "Static IP — FAILED", 16)
    else if dnsFailed
        MsgBox(msg, "Static IP Applied (DNS warning)", 48)
    else
        MsgBox(msg, "Static IP Applied", 64)
}

; --- Set adapter to DHCP (popup menu pick) ---
NetSetDhcp() {
    if !RequireAdmin("Set adapter to DHCP...")
        return
    adapters := GetAdapters()
    if adapters.Length == 0 {
        MsgBox("Could not list network adapters.", "Error", 48)
        return
    }
    ShowPickMenu(adapters, (chosenAdapter) => ApplyDhcp(chosenAdapter))
}

ApplyDhcp(chosenAdapter) {
    ; Remove the static IPv4 config completely — addresses, the static default
    ; route (else the old gateway lingers next to the DHCP one) and the static
    ; DNS servers — then turn DHCP on. IPv6 (incl. link-local) is left alone.
    psLines := PsScript("set-dhcp", Map("Adapter", chosenAdapter))
    output := Trim(PsCapture(psLines, "set_dhcp"), " `t`r`n")

    MsgBox("Adapter: " chosenAdapter " set to DHCP (address, gateway and DNS)"
        . (output != "" ? "`n`nOutput:`n" output : ""), "DHCP Applied", 64)
}

; --- Port check ---
NetPortCheck() {
    favs := LoadFavorites("PortFavorites")
    prompt := "Enter IP:port (e.g. 192.168.1.10:80)`nFor multiple, separate with commas:`n192.168.1.10:80, 192.168.1.10:502, 192.168.1.10:4840`n`n" FormatFavoritesPrompt(favs, "Recent targets: ")
    input := TbInputBox(prompt, "Port Check", "w500 h400")
    if input.Result != "OK" || input.Value = ""
        return

    ; Each comma-separated part may be a favorite number; every target must
    ; be host:port with a valid host and port 1-65535. Only valid ones are
    ; remembered; invalid ones are listed instead of silently dropped.
    targets := []
    invalid := ""
    for part in StrSplit(input.Value, ",") {
        entry := Trim(ResolveInput(Trim(part), favs))
        if entry = ""
            continue
        if RegExMatch(entry, "^([^:]+):(\d{1,5})$", &m) && IsValidAddress(entry, "host:port") {
            targets.Push({ip: m[1], port: Integer(m[2])})
            AddFavorite(entry, "PortFavorites")
        } else
            invalid .= "  " entry "`n"
    }

    if targets.Length == 0 {
        MsgBox("No valid host:port entries found." (invalid != "" ? "`n`nInvalid:`n" invalid : ""), "Port Check", 48)
        return
    }
    if invalid != ""
        Notify("Skipped invalid: " StrReplace(Trim(invalid), "`n", ", "), 4000)

    ; ConnectAsync + Wait(timeout): a plain Connect() waits ~21 s on a
    ; filtered port. Refused -> CLOSED; no answer in time -> FILTERED.
    ; 3 s, not less: Windows retries the SYN after a RST, so even a refused
    ; port takes ~2.1 s to report. Name lookup is done first so a DNS
    ; failure isn't mislabelled as FILTERED.
    targetList := []
    for t in targets
        targetList.Push(t.ip ":" t.port)
    psLines := PsScript("port-check", Map("Targets", targetList))
    tmpPs := PsWrite(psLines, "portcheck")
    try {
        RunTempPsVisible(tmpPs, "", false, "Port Check")
    } catch as err {
        ; Fallback: open a cmd window and run Test-NetConnection instead
        for t in targets
            Run('cmd /k powershell -NoProfile -Command "Test-NetConnection -ComputerName ' t.ip ' -Port ' t.port '"')
    }
}

; --- Browse to device (open IP in browser) ---
; Type http:// or https:// to pick directly; a bare address asks which
; (many routers / PLCs / printers only serve plain http).
NetBrowseToDevice() {
    addr := AskAddress("Enter IP address or hostname (optionally :port, /path):`n(e.g. 192.168.1.10 — or http://... / https://... to skip the choice)"
        , "Browse to Device", "url")
    if addr = ""
        return
    if RegExMatch(addr, "i)^https?://")
        Run(addr)
    else
        ShowPickMenu(["https://" addr, "http://" addr], (url) => Run(url))
}

; --- ARP table ---
NetArpTable() {
    arpOutput := RunCapture("arp -a")
    if InStr(arpOutput, "Error: ") {
        Run('cmd /k arp -a')
        return
    }
    ShowText("ARP Table", arpOutput)
    Notify("ARP table opened", 1500)
}

; --- Route table ---
NetRoutePrint() {
    routeOutput := RunCapture("route print")
    if InStr(routeOutput, "Error: ") {
        Run('cmd /k route print')
        return
    }
    ShowText("Route Table", routeOutput)
    Notify("Route table opened", 1500)
}

; --- Add route ---
; Admin is checked FIRST (auto-elevate relaunches — typed input would be lost).
NetRouteAdd() {
    if !RequireAdmin("Add route...")
        return
    r := AskRoute("Add Route", true)
    if r = ""
        return
    cmd := 'route add ' r.dest ' mask ' r.mask ' ' r.gw
    if r.metric != ""
        cmd .= ' metric ' r.metric
    Run('cmd /k ' cmd ' -p')  ; -p: persistent
}

; --- Delete route ---
NetRouteDelete() {
    if !RequireAdmin("Delete route...")
        return
    r := AskRoute("Delete Route", false)
    if r != ""
        Run('cmd /k route delete ' r.dest ' mask ' r.mask ' ' r.gw)
}

; Prompt for destination / mask / gateway (/ metric), each validated and
; re-asked until valid or cancelled. Returns {dest, mask, gw, metric} with
; the mask in dotted form (CIDR "/24" accepted), or "" on cancel.
AskRoute(title, withMetric) {
    dest := AskValidated("Destination network (e.g. 10.0.0.0)", title, "", (v) => IpToInt(v) >= 0 ? "" : "Not an IPv4 address.")
    if dest = ""
        return ""
    CheckMask(v) {
        r := SubnetCalc(dest " " v)
        if !r.ok
            return r.error
        if r.network != IpToInt(dest)  ; host bits set: route.exe rejects it
            return dest " has host bits set for this mask — did you mean " IntToIp(r.network) "?"
        return ""
    }
    mask := AskValidated("Subnet mask (e.g. 255.255.255.0 or /24)", title " — Mask", "255.255.255.0", CheckMask)
    if mask = ""
        return ""
    gw := AskValidated("Gateway (e.g. 192.168.1.1)", title " — Gateway", "", (v) => IpToInt(v) >= 0 ? "" : "Not an IPv4 address.")
    if gw = ""
        return ""
    metric := ""
    if withMetric {
        m := TbInputBox("Metric (optional, 1-9999, leave blank for auto)", title " — Metric", "w400 h150")
        if m.Result != "OK"
            return ""
        metric := Trim(m.Value)
        if metric != "" && !(RegExMatch(metric, "^\d{1,4}$") && Integer(metric) >= 1) {
            MsgBox("Metric must be a number from 1 to 9999.", title, 48)
            return ""
        }
    }
    return {dest: dest, mask: IntToIp(ParseMask(mask)), gw: gw, metric: metric}
}

; TbInputBox that re-asks (pre-filled) until check(value) returns "" (= OK).
; Returns the trimmed value, or "" when cancelled / left empty.
AskValidated(prompt, title, defaultVal, check) {
    value := defaultVal
    loop {
        r := TbInputBox(prompt, title, "w400 h150", value)
        if r.Result != "OK" || Trim(r.Value) = ""
            return ""
        value := Trim(r.Value)
        if (err := check(value)) = ""
            return value
        MsgBox(err, title, 48)
    }
}

; --- Reset routes / re-register DNS ---
NetRouteReset() {
    if !RequireAdmin("Reset routes")
        return
    ; Asked AFTER the admin check (auto-elevate relaunches and resumes here).
    ; 256 = second button (Cancel) is the default.
    if MsgBox("This clears ALL routes (persistent ones too), resets Winsock and the TCP/IP stack, "
        . "and flushes + re-registers DNS.`n`nThe network may drop and a reboot is needed.`n`nContinue?"
        , "Reset routes", 49 + 256) != "OK"
        return
    Run('cmd /k route -f && netsh winsock reset && netsh int ip reset && ipconfig /flushdns && ipconfig /registerdns && echo Routes reset complete. Reboot recommended. && pause')
}

; ============================================================
; NEW NETWORKING COMMANDS
; ============================================================

; --- Wake-on-LAN ---
NetWakeOnLan() {
    favs := LoadFavorites("MacFavorites")
    prompt := "Enter MAC address (e.g. AA:BB:CC:DD:EE:FF)`n`n" FormatFavoritesPrompt(favs, "Recent MACs: ")
    input := TbInputBox(prompt, "Wake-on-LAN", "w500 h350")
    if input.Result != "OK" || input.Value = ""
        return

    resolved := ResolveInput(input.Value, favs)
    mac := StrUpper(RegExReplace(Trim(resolved), "[-\s]", ":"))
    if !RegExMatch(mac, "^([0-9A-F]{2}:){5}[0-9A-F]{2}$") {
        MsgBox("Invalid MAC address format.`nExpected: AA:BB:CC:DD:EE:FF", "Wake-on-LAN", 48)
        return
    }
    AddFavorite(mac, "MacFavorites")  ; only valid MACs, in one normalized form

    ; ps\wake-on-lan.ps1 builds the packet: 6 x FF + 16 x MAC, UDP broadcast, port 9
    tmpPs := PsWrite(PsScript("wake-on-lan", Map("Mac", mac)), "wol")
    try {
        ; the window itself reports the result (and stays until a key is pressed)
        RunTempPsVisible(tmpPs, "", false, "Wake-on-LAN")
    } catch as err {
        MsgBox("Failed to send WOL packet:`n" err.Message, "Wake-on-LAN", 48)
    }
}

; --- SSH to device ---
NetSsh() {
    addr := AskAddress("Enter IP or hostname for SSH (optionally user@host):", "SSH to Device", "user@host", "w500 h350")
    if addr = ""
        return
    ; Try Windows Terminal SSH first, then fall back to cmd
    if HasWindowsTerminal()
        Run('wt.exe ssh "' addr '"')
    else
        Run('cmd /k ssh "' addr '"')
}

; --- RDP to device ---
NetRdp() {
    addr := AskAddress("Enter IP or hostname for RDP (optionally :port):", "RDP to Device", "host:port", "w500 h350")
    if addr != ""
        Run('mstsc /v:"' addr '"')
}

; --- Scan subnet: async ping sweep of a /24 + DNS resolve ---
NetIpScanner() {
    input := TbInputBox("Enter subnet (first 3 octets, e.g. 192.168.1):", "Scan Subnet", "w400 h160")
    if input.Result != "OK"
        return
    subnet := Trim(input.Value)
    if !RegExMatch(subnet, "^(\d{1,3}\.){2}\d{1,3}$") || IpToInt(subnet ".1") < 0 {  ; also rejects octets > 255
        MsgBox("Invalid subnet. Expected format: 192.168.1", "Scan Subnet", 48)
        return
    }

    psLines := PsScript("ip-scan", Map("Subnet", subnet))
    tmpPs := PsWrite(psLines, "scan")
    RunTempPsVisible(tmpPs, "", false, "Subnet Scanner")
}

; --- Subnet calculator ---
NetSubnetCalc() {
    input := TbInputBox("Enter IP and mask:`n(e.g. 192.168.1.130 /24 or 192.168.1.130 255.255.255.0)", "Subnet Calculator", "w450 h170")
    if input.Result != "OK" || input.Value = ""
        return

    r := SubnetCalc(input.Value)
    if !r.ok {
        MsgBox(r.error, "Subnet Calculator", 48)
        return
    }
    ipText := IntToIp(r.ip)
    msg := "IP:       " ipText "`n"
    msg .= "Mask:     " IntToIp(r.mask) " (/" r.cidr ")`n`n"
    msg .= "Network:  " IntToIp(r.network) "`n"
    msg .= "Broadcast:" IntToIp(r.broadcast) "`n"
    if r.hosts > 1 {
        msg .= "First host: " IntToIp(r.network + 1) "`n"
        msg .= "Last host:  " IntToIp(r.broadcast - 1) "`n"
    }
    msg .= "Usable hosts: " r.hosts
    A_Clipboard := msg
    MsgBox(msg "`n`n(Copied to clipboard)", "Subnet Calculator — " ipText "/" r.cidr, 64)
}

; --- Set DNS on adapter (quick presets) ---
NetDnsToggle() {
    if !RequireAdmin("Set DNS on adapter")
        return
    adapters := GetAdapters()
    if adapters.Length == 0 {
        MsgBox("Could not list network adapters.", "Error", 48)
        return
    }
    ShowPickMenu(adapters, (adapter) => PickDnsPreset(adapter))
}

PickDnsPreset(adapter) {
    presets := ["Cloudflare (1.1.1.1)", "Google (8.8.8.8)", "DHCP (automatic)"]
    ShowPickMenu(presets, (preset) => ApplyDnsPreset(adapter, preset))
}

ApplyDnsPreset(adapter, preset) {
    if !RequireAdmin("Set DNS on adapter")
        return
    output := ""
    if preset = "Cloudflare (1.1.1.1)" {
        output := RunCapture('netsh interface ip delete dns "' adapter '" all')
        output .= RunCapture('netsh interface ip set dns "' adapter '" static 1.1.1.1 primary')
        output .= RunCapture('netsh interface ip add dns "' adapter '" 1.0.0.1 index=2')
    } else if preset = "Google (8.8.8.8)" {
        output := RunCapture('netsh interface ip delete dns "' adapter '" all')
        output .= RunCapture('netsh interface ip set dns "' adapter '" static 8.8.8.8 primary')
        output .= RunCapture('netsh interface ip add dns "' adapter '" 8.8.4.4 index=2')
    } else {
        output := RunCapture('netsh interface ip delete dns "' adapter '" all')
        output .= RunCapture('netsh interface ip set dns "' adapter '" dhcp')
    }
    MsgBox("Adapter: " adapter "`nPreset: " preset "`n`nOutput:`n" output, "DNS Set", 64)
}

; --- Internet speed test: Cloudflare primary, OVH/httpbin fallbacks, dynamic sizes ---
NetSpeedTest() {
    psLines := PsScript("speed-test")
    tmpPs := PsWrite(psLines, "speedtest")
    RunTempPsVisible(tmpPs, "", true, "Internet Speed Test")  ; -NoExit: window stays open even on crash
}

; ============================================================
; PS-BASED INFO TOOLS
; One recipe, many tools: the PowerShell lives in ps\<name>.ps1 (plain files
; you can open, edit and test on their own). PsScript("name", Map(...)) loads
; one, prefixing a `$Var = '<quoted value>'` line per Map entry, so values
; (adapter names, URLs, paths) never need hand-quoting. PsShowAsync() runs
; it hidden in the background and shows the text in the themed console.
; Rules for ps\*.ps1: ASCII only (CI checks it); list injected variables
; in the header comment; the temp copy Toolbox runs gets a BOM, so
; non-ASCII VALUES are safe.
; ============================================================

; --- Show DNS cache (which names did this PC resolve recently?) ---
NetDnsCache() {
    psLines := PsScript("dns-cache")
    PsShowAsync(psLines, "dnscache", "DNS Cache")
}

; --- Show current Wi-Fi connection details (SSID, channel, speed) ---
NetWifiDetails() {
    output := RunCapture("netsh wlan show interfaces")
    ShowText("Wi-Fi Connection Details", output)
}

; --- Show Wi-Fi networks in range (SSID, signal, BSSID/channels) ---
NetWifiNetworks() {
    output := RunCapture("netsh wlan show networks mode=bssid")
    ShowText("Wi-Fi Networks In Range", output)
}

; --- Show saved Wi-Fi profiles AND their plaintext passwords ---
; netsh only reveals keys to an elevated prompt, hence RequireAdmin.
; "Key Content" is the EN label of the password line; on non-English
; Windows we fall back to dumping the whole profile block so the key
; can still be found by eye.
NetWifiPasswords() {
    if !RequireAdmin("Wi-Fi profiles & passwords")
        return
    psLines := PsScript("wifi-passwords")
    PsShowAsync(psLines, "wifipw", "Wi-Fi Profiles & Passwords")
}

; --- Show TCP ports that are listening + the process that owns them ---
NetListeningPorts() {
    psLines := PsScript("listening-ports")
    PsShowAsync(psLines, "ports", "Listening Ports (TCP)")
}

; --- Show folders this PC shares on the network (SMB) ---
NetSmbShares() {
    psLines := PsScript("smb-shares")
    PsShowAsync(psLines, "smb", "Shared Folders (SMB)")
}

; --- Show public IP / ISP and copy the IP to the clipboard ---
NetPublicIp() {
    psLines := PsScript("public-ip")
    Done(output, *) {
        if RegExMatch(output, "IP:\s+(\S+)", &m) {
            A_Clipboard := Trim(m[1])
            Notify("IP copied to clipboard", 1500)
        }
        ShowText("Public IP", output)
    }
    PsCaptureAsync(psLines, "publicip", Done, "Public IP")
}

; --- Test a website: HTTP status code + response time ---
NetTestWebsite() {
    ; Pre-fill the box from the clipboard when it looks like a URL
    clip := Trim(A_Clipboard)
    defUrl := RegExMatch(clip, "i)^https?://\S+$") ? clip : ""
    input := TbInputBox("URL to test:`n(bare domains get https:// added)", "Test Website", "w450 h170", defUrl)
    if input.Result != "OK" || Trim(input.Value) = ""
        return
    url := Trim(input.Value)
    if !RegExMatch(url, "i)^https?://")
        url := "https://" url
    ; Quote chars as data — see the cheat-sheet above
    sq := "'"
    psLines := PsScript("website-test", Map("Url", url))
    PsShowAsync(psLines, "webtest", "Website Test")
}

; --- Show the hosts file (static name overrides) ---
NetHostsFile() {
    hostsPath := A_WinDir "\System32\drivers\etc\hosts"
    if !FileExist(hostsPath) {
        MsgBox("Hosts file not found at:`n" hostsPath, "Hosts File", 48)
        return
    }
    content := FileRead(hostsPath, "UTF-8")
    ShowText("Hosts File (" hostsPath ")", content)
}
