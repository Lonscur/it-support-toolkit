# L1 Help Desk & Infrastructure Troubleshooting Checklist

## 1. Network & Connectivity (Bottom-Up Isolation)
1. **Physical / Link:** Verify link state (`ipconfig` / `Get-NetAdapter` on Windows, `ip -br link` on Linux).
2. **IP & Subnetting:** Confirm valid IPv4 (avoid `169.254.x.x` APIPA) and check subnet mask matches the segment (`ipconfig /all` or `ip addr`).
3. **Gateway:** Ping default gateway (`ping <gateway>`) to separate LAN/Wi-Fi problems from WAN/ISP outages.
4. **DNS Resolution:** Test `nslookup <domain>` or `Resolve-DnsName <domain>`. If IP works (`ping 1.1.1.1`) but names fail, inspect DNS configuration or flush cache (`ipconfig /flushdns`).
5. **Port / Firewall:** Verify target TCP port (`Test-NetConnection <host> -Port <port>` or `ss -tulpn` / `firewall-cmd --list-all`).

---

## 2. Windows 10/11 & Active Directory Checklist
- **Domain Membership & User Identity:** Check `whoami` and `systeminfo | findstr /B /C:"Domain"`.
- **Group Policy (GPO) Issues (mapped drives, desktop/wallpaper rules, restrictions):**
  - Inspect applied policies: `gpresult /r`
  - Force policy refresh: `gpupdate /force`
- **Shared Folders & Permissions:**
  - Verify network path reachability (`\\server\share`) and distinguish **Share permissions** vs. **NTFS Security permissions**.
  - Check active mapped drives (`net use`).
- **Printer Queue Stuck:** Restart `Spooler` service and clear `C:\Windows\System32\spool\PRINTERS` only if authorized.

---

## 3. Linux Server Triage (Rocky Linux / Debian / Kali)
- **Service Down:** `systemctl status <service>` and `journalctl -u <service> -n 50 --no-pager`
- **Disk Full (common DB/log failure cause):** `df -h` and `du -sh /var/log/*`
- **Firewall Blocking App/DB:** `firewall-cmd --list-all` (Rocky/RHEL) or `ufw status` (Debian/Ubuntu)

---

## 4. Ticket Escalation Template (L1 -> L2)
Before escalating an unresolved incident, always attach:
- **User / Asset:** Username, Hostname, IPv4, Location/VLAN.
- **Exact Error:** Screenshot or exact error code + timestamp.
- **Scope:** Single user or multiple users in the same subnet/department?
- **Steps Already Tested:** Ping gateway, DNS test, service restart, `Get-SystemHealthReport.ps1` output.
