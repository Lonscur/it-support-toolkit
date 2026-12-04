<#
.SYNOPSIS
    Generates a read-only L1 IT Support health & network diagnostic report for Windows endpoints.

.DESCRIPTION
    Collects OS/uptime, Active Directory domain or workgroup context, CPU/RAM/disk utilization,
    active IPv4 network configuration, gateway & DNS connectivity tests, core support service states,
    and recent System error logs for fast Help Desk triage.

.PARAMETER DnsTestHost
    Hostname to test DNS resolution against (default: github.com).

.PARAMETER DiskWarnFreePercent
    Free disk percentage threshold below which a warning tag is shown (default: 15).

.PARAMETER ExportPath
    Optional file path to save the diagnostic output for ticket attachment.
#>
[CmdletBinding()]
param(
    [string]$DnsTestHost = "github.com",
    [int]$DiskWarnFreePercent = 15,
    [string]$ExportPath = ""
)

$ErrorActionPreference = "SilentlyContinue"
$lines = New-Object System.Collections.Generic.List[string]

function Add-Section {
    param([string]$Title)
    $lines.Add("")
    $lines.Add("=== $Title ===")
}

$now = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$lines.Add("WINDOWS IT SUPPORT DIAGNOSTIC REPORT | Generated: $now")

# 1. System & Domain / AD Context
Add-Section "1. SYSTEM & ACTIVE DIRECTORY CONTEXT"
$cs = Get-CimInstance Win32_ComputerSystem
$os = Get-CimInstance Win32_OperatingSystem
$uptime = (Get-Date) - $os.LastBootUpTime
$domainStatus = if ($cs.PartOfDomain) { "Domain ($($cs.Domain))" } else { "Workgroup ($($cs.Workgroup))" }

$lines.Add("Hostname     : $($env:COMPUTERNAME)")
$lines.Add("Current User : $(whoami)")
$lines.Add("Domain/Group : $domainStatus")
$lines.Add("OS           : $($os.Caption) ($($os.Version))")
$lines.Add("Uptime       : $($uptime.Days)d $($uptime.Hours)h $($uptime.Minutes)m")

# 2. CPU, Memory & Disks
Add-Section "2. RESOURCES (CPU / RAM / DISK)"
$cpuLoad = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
$totalMemGB = [Math]::Round($cs.TotalPhysicalMemory / 1GB, 2)
$freeMemGB = [Math]::Round($os.FreePhysicalMemory / 1MB, 2)
$usedMemGB = [Math]::Round($totalMemGB - $freeMemGB, 2)

$lines.Add("CPU Load     : $cpuLoad%")
$lines.Add("RAM Usage    : $usedMemGB GB / $totalMemGB GB used ($freeMemGB GB free)")

$disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3"
foreach ($d in $disks) {
    $sizeGB = [Math]::Round($d.Size / 1GB, 2)
    $freeGB = [Math]::Round($d.FreeSpace / 1GB, 2)
    $freePct = if ($d.Size -gt 0) { [Math]::Round(($d.FreeSpace / $d.Size) * 100, 1) } else { 0 }
    $flag = if ($freePct -lt $DiskWarnFreePercent) { " [WARN: LOW SPACE]" } else { " [OK]" }
    $lines.Add("Drive $($d.DeviceID)     : $freeGB GB free of $sizeGB GB ($freePct%)$flag")
}

# 3. Network & Connectivity
Add-Section "3. NETWORK & DNS CONNECTIVITY"
$ipConfigs = Get-NetIPConfiguration | Where-Object { $_.IPv4Address -ne $null }
foreach ($cfg in $ipConfigs) {
    $ipv4 = ($cfg.IPv4Address | Select-Object -ExpandProperty IPAddress) -join ", "
    $gw = ($cfg.IPv4DefaultGateway | Select-Object -ExpandProperty NextHop) -join ", "
    $dns = ($cfg.DNSServer | Where-Object { $_.AddressFamily -eq 2 } | Select-Object -ExpandProperty ServerAddresses) -join ", "
    $lines.Add("Adapter      : $($cfg.InterfaceAlias)")
    $lines.Add("  IPv4       : $ipv4")
    $lines.Add("  Gateway    : $(if ($gw) { $gw } else { 'None' })")
    $lines.Add("  DNS        : $(if ($dns) { $dns } else { 'None' })")
    if ($gw) {
        $pingOk = Test-Connection -ComputerName $gw -Count 1 -Quiet
        $lines.Add("  GW Ping    : $(if ($pingOk) { 'Reachable' } else { 'Unreachable' })")
    }
}

$dnsResolved = Resolve-DnsName -Name $DnsTestHost -Type A
if ($dnsResolved) {
    $resolvedIp = ($dnsResolved | Where-Object { $_.IPAddress } | Select-Object -First 1 -ExpandProperty IPAddress)
    $lines.Add("DNS Test ($DnsTestHost) : OK ($resolvedIp)")
} else {
    $lines.Add("DNS Test ($DnsTestHost) : FAILED")
}

# 4. Core IT Support Services
Add-Section "4. CORE WINDOWS SUPPORT SERVICES"
$serviceNames = @("Dhcp", "Dnscache", "LanmanWorkstation", "Spooler", "W32Time")
foreach ($svcName in $serviceNames) {
    $svc = Get-Service -Name $svcName
    if ($svc) {
        $lines.Add(("{0,-20} : {1} (Start: {2})" -f $svc.Name, $svc.Status, $svc.StartType))
    }
}

# 5. Recent System Errors
Add-Section "5. RECENT SYSTEM LOG ERRORS (TOP 5)"
$events = Get-WinEvent -FilterHashtable @{ LogName = 'System'; Level = 2 } -MaxEvents 5
if ($events) {
    foreach ($ev in $events) {
        $msg = ($ev.Message -replace "\r?\n", " ").Trim()
        if ($msg.Length -gt 110) { $msg = $msg.Substring(0, 107) + "..." }
        $lines.Add("[$($ev.TimeCreated.ToString('yyyy-MM-dd HH:mm'))] ID $($ev.Id) ($($ev.ProviderName)): $msg")
    }
} else {
    $lines.Add("No recent critical/error System events found.")
}

$report = $lines -join [Environment]::NewLine
Write-Output $report

if ($ExportPath) {
    $report | Out-File -FilePath $ExportPath -Encoding utf8
    Write-Output "`nReport saved to: $ExportPath"
}
