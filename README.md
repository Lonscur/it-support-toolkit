# IT Support & Infrastructure Diagnostic Toolkit

[![PowerShell](https://img.shields.io/badge/Windows-PowerShell_5.1%2B-111111?style=flat-square&logo=powershell)](scripts/windows/Get-SystemHealthReport.ps1)
[![Bash](https://img.shields.io/badge/Linux-Bash_Script-111111?style=flat-square&logo=gnubash&logoColor=white)](scripts/linux/linux-health-check.sh)
[![Docs](https://img.shields.io/badge/Runbook-L1_Troubleshooting-111111?style=flat-square)](docs/troubleshooting-checklist.md)

Lightweight, read-only **L1 IT Support & Systems Administration toolkit** designed to standardize endpoint triage, network diagnostics, and incident documentation before escalating tickets to L2/Infrastructure teams.

---

## Diagnostic Triage Flow

```mermaid
flowchart TD
    A["Ticket Reported (User / Endpoint)"] --> B["Run System Health Script"]
    B --> C{"Local Resources OK? (CPU / RAM / Disk)"}
    C -- No --> D["Free Disk / Restart Stuck Service / Log Event"]
    C -- Yes --> E{"Network & DNS OK? (IP / Gateway / DNS)"}
    E -- No --> F["Check Cable/Wi-Fi, DHCP, Subnet & DNS Resolution"]
    E -- Yes --> G{"Domain / GPO / Permissions Issue?"}
    G -- Yes --> H["Verify AD Account, gpupdate /force & Share/NTFS ACLs"]
    G -- No --> I["Attach Diagnostic Report & Escalate to L2"]
```

---

## Repository Structure

```text
it-support-toolkit/
├── README.md
├── .gitignore
├── docs/
│   └── troubleshooting-checklist.md   # Step-by-step L1 Help Desk & AD/Linux runbook
└── scripts/
    ├── windows/
    │   └── Get-SystemHealthReport.ps1 # Windows 10/11 & Domain endpoint diagnostic script
    └── linux/
        └── linux-health-check.sh      # Rocky Linux / Debian/Kali quick triage script
```

---

## Quick Usage

### 1. Windows Endpoint Triage (`PowerShell`)

Run a read-only diagnostic snapshot on Windows 10/11 (workgroup or Active Directory domain-joined):

```powershell
# Print snapshot in terminal
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\windows\Get-SystemHealthReport.ps1

# Export report to attach to a support ticket
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\windows\Get-SystemHealthReport.ps1 -DnsTestHost "github.com" -ExportPath ".\ticket-report.txt"
```

What it collects:
- **System & Domain Context:** Hostname, OS version, uptime, Workgroup vs. Active Directory domain, current user (`whoami`).
- **Hardware Utilization:** CPU load percentage, RAM usage, and logical disk free space with low-space warnings.
- **Network & DNS:** Active IPv4 interfaces, default gateway, DNS servers, gateway reachability, and DNS resolution test.
- **Core Services & Logs:** Status of `Dhcp`, `Dnscache`, `Spooler`, `W32Time`, `LanmanWorkstation`, and top 5 recent `System` error events.

### 2. Linux Server / Endpoint Triage (`Bash`)

Run on Rocky Linux, Ubuntu, or Kali Linux:

```bash
chmod +x scripts/linux/linux-health-check.sh
./scripts/linux/linux-health-check.sh
```

What it checks:
- Host & kernel info, uptime, load average, RAM (`free -h`), and disk usage (`df -h`).
- Network interfaces (`ip -br addr`), default route, DNS (`/etc/resolv.conf`), and listening sockets (`ss -tulpn`).
- Failed `systemd` units (`systemctl --failed`), `firewalld`/`ufw` state, and latest system errors (`journalctl`).

---

## Documentation

- See [docs/troubleshooting-checklist.md](docs/troubleshooting-checklist.md) for the structured **Help Desk L1 checklist** (Networking/Subnetting, Windows/Active Directory GPO & Shared Folders, Linux Services, and Ticket Escalation template).
