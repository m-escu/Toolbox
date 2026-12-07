; ============================================================
; SYSTEM COMMANDS
; ============================================================

; --- Toggle Wi-Fi ---
ToggleWifi() {
    if !RequireAdmin("Toggle Wi-Fi")
        return
    ; ps\wifi-detect.ps1: first physical 802.11 adapter (NdisPhysicalMedium 9) -> "Name|Status"
    out := Trim(PsCapture(PsScript("wifi-detect"), "wifi"))
    if !RegExMatch(out, "^([^\r\n|]+)\|(\w+)$", &m) {
        MsgBox("No Wi-Fi adapter detected.", "Wi-Fi Toggle", 48)
        return
    }
    wifiAdapter := m[1], status := m[2]
    ; Status is Up / Disconnected / Disabled — only "Disabled" means switched off
    action := (status = "Disabled") ? "enable" : "disable"
    Run('cmd /k netsh interface set interface "' wifiAdapter '" ' action)
    Notify(wifiAdapter " " action "d", 2000)
}

; ============================================================
; NEW SYSTEM COMMANDS
; ============================================================

; Delay in whole seconds from user text; -1 when invalid (blank, "5s", negative,
; beyond shutdown.exe's 10-year limit). A typo must never mean "immediately".
ParseDelaySeconds(text) {
    text := Trim(text)
    if !RegExMatch(text, "^\d{1,9}$")
        return -1
    secs := Integer(text)
    return secs <= 315360000 ? secs : -1
}

; --- Restart ---
SysRestart() {
    if !RequireAdmin("Restart...")
        return
    delay := TbInputBox("Restart delay in seconds (0 = immediate):", "Restart", "w350 h160", "0")
    if delay.Result != "OK"
        return
    secs := ParseDelaySeconds(delay.Value)
    if secs < 0 {
        MsgBox("Enter a whole number of seconds (0 = immediate).", "Restart", 48)
        return
    }
    ; Confirmation safeguard (INI-toggleable: ConfirmRestart in [Settings], default 1)
    confirm := IniRead(favoritesFile, "Settings", "ConfirmRestart", "1")
    if confirm = "1" {
        delayText := secs > 0 ? "in " secs " seconds" : "immediately"
        result := MsgBox("Restart " delayText "?`n`nThis cannot be undone.", "Confirm Restart", 49)  ; OK+Cancel with ! icon
        if result != "OK"
            return
    }
    Run('cmd /k shutdown /r /t ' secs)
}

; --- Shutdown ---
SysShutdown() {
    if !RequireAdmin("Shutdown...")
        return
    delay := TbInputBox("Shutdown delay in seconds (0 = immediate):", "Shutdown", "w350 h160", "0")
    if delay.Result != "OK"
        return
    secs := ParseDelaySeconds(delay.Value)
    if secs < 0 {
        MsgBox("Enter a whole number of seconds (0 = immediate).", "Shutdown", 48)
        return
    }
    ; Confirmation safeguard (INI-toggleable: ConfirmShutdown in [Settings], default 1)
    confirm := IniRead(favoritesFile, "Settings", "ConfirmShutdown", "1")
    if confirm = "1" {
        delayText := secs > 0 ? "in " secs " seconds" : "immediately"
        result := MsgBox("Shutdown " delayText "?`n`nThis cannot be undone.", "Confirm Shutdown", 49)  ; OK+Cancel with ! icon
        if result != "OK"
            return
    }
    Run('cmd /k shutdown /s /t ' secs)
}

; --- Abort a pending (delayed) shutdown / restart ---
; shutdown /a exits 1116 (ERROR_NO_SHUTDOWN_IN_PROGRESS) when nothing is pending
SysAbortShutdown() {
    out := Trim(RunCapture("shutdown /a", &rc), " `t`r`n")
    if rc = 0
        Notify("Pending shutdown / restart aborted.", 2500)
    else if rc = 1116
        Notify("No shutdown or restart is pending.", 2500)
    else
        MsgBox("shutdown /a failed (exit " rc "):`n`n" out, "Abort Shutdown", 48)
}

; Image name for taskkill /IM: letters, digits, space, . _ + ( ) * - only.
; The value is placed inside quotes on an elevated command line, so quotes,
; % (cmd expansion) and & | < > ^ must never get through.
IsValidProcessName(s) {
    return RegExMatch(s, "^[\w .+()*-]+$") > 0
}

; --- Kill process by name ---
SysKillProcess() {
    if !RequireAdmin("Kill process...")
        return
    input := TbInputBox("Enter process name (e.g. notepad.exe):", "Kill Process", "w400 h160")
    if input.Result = "OK" && Trim(input.Value) != "" {
        procName := Trim(input.Value)
        if !IsValidProcessName(procName) {
            MsgBox("'" procName "' is not a valid process name.`n`nAllowed: letters, digits, space and . _ + ( ) * -", "Kill Process", 48)
            return
        }
        if !InStr(procName, ".")
            procName .= ".exe"
        ; RunCapture merges stderr — taskkill reports "not found" there
        output := Trim(RunCapture('taskkill /F /IM "' procName '"'))
        MsgBox(output != "" ? output : "(no output)", "Kill Process: " procName, 64)
    }
}

; Helper: proper Unix epoch via GetSystemTimeAsFileTime
GetUnixEpoch() {
    ft := Buffer(8, 0)
    DllCall("GetSystemTimeAsFileTime", "Ptr", ft)
    fileTime := NumGet(ft, 0, "Int64")
    return fileTime // 10000000 - 11644473600
}

; ============================================================
; SYSTEM INFO COMMANDS
; ============================================================

; --- Copy computer name / IP / username to clipboard ---
GetLocalIps() {
    psLines := PsScript("local-ips")
    output := PsCapture(psLines, "ips")
    return output
}

CopyInfoItem(what) {
    text := ""
    if what = "computername"
        text := A_ComputerName
    else if what = "user"
        text := A_UserName
    else if what = "ip"
        text := StrReplace(Trim(GetLocalIps()), "`r`n", ", ")
    else if what = "all" {
        ip := StrReplace(Trim(GetLocalIps()), "`r`n", ", ")
        text := "Host: " A_ComputerName "`nUser: " A_UserName "`nIP: " ip
    }
    if text != "" {
        A_Clipboard := text
        Notify("Copied: " StrReplace(text, "`n", "  "), 2500)
    } else {
        Notify("Could not get info.", 2000)
    }
}

; --- Uptime & disk space ---
SysUptimeDisk() {
    psLines := PsScript("uptime-disk")
    PsCaptureAsync(psLines, "uptime", (output, *) => MsgBox(output, "Uptime & Disk Space", 64), "Uptime & Disk Space")
}

; --- Recent event log errors ---
SysEventErrors() {
    psLines := PsScript("event-errors")
    PsShowAsync(psLines, "events", "Event Log Errors (System)")
}

; --- Reduce working set of running processes (free RAM) ---
SysReduceWorkingSet() {
    if !RequireAdmin("Reduce working set")
        return
    psLines := PsScript("reduce-working-set")
    PsCaptureAsync(psLines, "trimmem", (output, *) => MsgBox(output, "Reduce Working Set", 64), "Reduce Working Set")
}

; --- Clean temp folder (delete contents of %TEMP%, skip in-use files) ---
SysCleanTemp() {
    result := MsgBox("Delete the contents of your temp folder?`n`n" A_Temp "`n`nFiles currently in use are skipped automatically.", "Clean Temp Folder", 49)
    if result != "OK"
        return
    psLines := PsScript("clean-temp")
    PsCaptureAsync(psLines, "cleantemp", (output, *) => MsgBox(output, "Clean Temp Folder", 64), "Clean Temp Folder")
}

; Subsequence fuzzy match: every needle char must appear in order.
; Returns gap-sum score (lower = tighter), or -1 if no match.
FuzzyScore(needle, hay) {
    pos := 1, score := 0
    for , ch in StrSplit(needle) {
        found := InStr(hay, ch, true, pos)
        if found = 0
            return -1
        score += found - pos  ; consecutive chars add 1, skips add more
        pos := found + 1
    }
    return score
}

; ============================================================
; PS-BASED SYSTEM INFO TOOLS
; Same recipe as the Network.ahk info tools: PsScript("name") loads
; ps\<name>.ps1 -> PsShowAsync() -> ShowText() into the themed console.
; ============================================================

; --- System info summary (OS, PC, CPU, RAM, BIOS, GPU, uptime) ---
SysInfoSummary() {
    psLines := PsScript("sys-info")
    PsShowAsync(psLines, "sysinfo", "System Info")
}

; --- Startup programs: startup folders + registry Run keys ---
SysStartupItems() {
    psLines := PsScript("startup-items")
    PsShowAsync(psLines, "startup", "Startup Programs")
}

; --- Top processes by memory and by CPU time ---
SysTopProcesses() {
    psLines := PsScript("top-processes")
    PsShowAsync(psLines, "topproc", "Top Processes")
}

; --- Running services ---
SysRunningServices() {
    psLines := PsScript("running-services")
    PsShowAsync(psLines, "services", "Running Services")
}

; --- Installed applications (from the registry uninstall keys) ---
SysInstalledApps() {
    psLines := PsScript("installed-apps")
    PsShowAsync(psLines, "apps", "Installed Applications")
}

; --- Windows updates (hotfixes) history ---
SysUpdateHistory() {
    psLines := PsScript("update-history")
    PsShowAsync(psLines, "updates", "Windows Update History")
}

; --- Disk health: SMART-style status, temperature, SSD wear ---
SysDiskHealth() {
    psLines := PsScript("disk-health")
    PsShowAsync(psLines, "disk", "Disk Health (SMART)")
}

; --- Battery status + full HTML battery report (opens in browser) ---
SysBattery() {
    psLines := PsScript("battery")
    PsShowAsync(psLines, "battery", "Battery Status")
}

; --- Display & GPU info (driver, resolution, connected monitors) ---
SysGpuInfo() {
    psLines := PsScript("gpu-info")
    PsShowAsync(psLines, "gpu", "Display & GPU")
}

; --- Installed printers (default one marked) ---
SysPrinters() {
    psLines := PsScript("printers")
    PsShowAsync(psLines, "printers", "Installed Printers")
}

; --- Power plans: pick one from a popup menu and activate it ---
SysPowerPlans() {
    output := RunCapture("powercfg /list")
    plans := []
    ; Match ANY GUID followed by "(name)" — locale-independent parsing,
    ; the asterisk marking the active plan is kept as a flag.
    loop parse output, "`n", "`r" {
        if RegExMatch(A_LoopField, "i)([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})\s+\((.+?)\)\s*(\*)?", &m)
            plans.Push({guid: m[1], name: Trim(m[2]), active: (m[3] != "")})
    }
    if plans.Length = 0 {
        MsgBox("Could not read the power plan list.", "Power Plans", 48)
        return
    }
    items := []
    for i, p in plans
        items.Push("[" i "] " p.name (p.active ? "  [active]" : ""))
    ShowPickMenu(items, (choice) => ApplyPowerPlan(choice, plans))
}

ApplyPowerPlan(choice, plans) {
    if !RegExMatch(choice, "^\[(\d+)\]", &m)
        return
    idx := Integer(m[1])
    if idx < 1 || idx > plans.Length
        return
    p := plans[idx]
    RunCapture("powercfg /setactive " p.guid)
    Notify("Power plan: " p.name, 2000)
}

; --- Windows activation status ---
SysActivation() {
    psLines := PsScript("activation")
    PsShowAsync(psLines, "activation", "Windows Activation")
}

; --- Copy the OEM BIOS product key (empty on retail/digital licenses) ---
SysCopyProductKey() {
    psLines := PsScript("product-key")
    output := Trim(PsCapture(psLines, "oemkey"))
    if output = "" {
        MsgBox("No OEM key is embedded in this PC's firmware.`n(Retail or digital-license Windows installs don't have one.)", "Windows Product Key", 64)
        return
    }
    A_Clipboard := output
    Notify("Product key copied: " output, 3000)
}

; --- Open the Environment Variables editor directly ---
SysEditEnvVars() {
    Run("rundll32 sysdm.cpl,EditEnvironmentVariables")
}
