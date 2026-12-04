#!/usr/bin/env bash
set -euo pipefail

# Read-only Linux L1 Support & Infrastructure Health Check
# Tested for Rocky Linux / RHEL-family and Debian/Ubuntu/Kali systems.

echo "LINUX SUPPORT HEALTH CHECK | $(date '+%Y-%m-%d %H:%M:%S')"

echo ""
echo "=== 1. HOST & UPTIME ==="
hostname
if command -v hostnamectl >/dev/null 2>&1; then
  hostnamectl | grep -E "Operating System|Kernel|Architecture" || true
fi
uptime

echo ""
echo "=== 2. MEMORY & DISK USAGE ==="
free -h
echo "---"
df -hT -x tmpfs -x devtmpfs

echo ""
echo "=== 3. NETWORK & DNS ==="
ip -br addr
echo "Default route:"
ip route show default || true
echo "DNS servers (/etc/resolv.conf):"
grep -E "^nameserver" /etc/resolv.conf || true

echo ""
echo "=== 4. LISTENING PORTS ==="
if command -v ss >/dev/null 2>&1; then
  ss -tulpn | head -n 20
fi

echo ""
echo "=== 5. SYSTEMD & FIREWALL ==="
if command -v systemctl >/dev/null 2>&1; then
  systemctl --failed --no-pager || true
fi
if command -v firewall-cmd >/dev/null 2>&1; then
  echo "firewalld: $(firewall-cmd --state 2>/dev/null || echo 'inactive/permission denied')"
elif command -v ufw >/dev/null 2>&1; then
  ufw status 2>/dev/null || true
fi

echo ""
echo "=== 6. RECENT JOURNAL ERRORS (LAST 10) ==="
if command -v journalctl >/dev/null 2>&1; then
  journalctl -p err -n 10 --no-pager 2>/dev/null || echo "Run with sudo/adm permissions to read full journal."
fi
