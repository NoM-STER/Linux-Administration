#!/usr/bin/env bash
set -u
umask 077
LOG="$HOME/network-toolkit-$(date +%Y%m%d-%H%M%S).log"
touch "$LOG" || exit 1
run() {
  printf '\n[%s] %s\n' "$(date -Is)" "$*" | tee -a "$LOG"
  if ! command -v "$1" >/dev/null; then echo "Missing command: $1" | tee -a "$LOG"; return 1; fi
  "$@" 2>&1 | tee -a "$LOG"
  local rc=${PIPESTATUS[0]}
  echo "Exit status: $rc" | tee -a "$LOG"
  logger -t network-toolkit -- "$1 status=$rc" 2>/dev/null || true
  return "$rc"
}
msg() { echo "$*" | tee -a "$LOG"; }
host_input() { read -rp 'Host (domain or IP): ' host; [[ "$host" =~ ^[a-zA-Z0-9][a-zA-Z0-9.:-]*$ ]] || { msg 'Invalid host'; return 1; }; }
connectivity() { host_input || return; run ping -c 4 -W 2 "$host" || msg 'Check interface, gateway and ICMP filtering; ping failure alone does not prove an outage.'; run traceroute -n -m 15 -q 1 -w 2 "$host" || msg 'Check routing or filtering.'; }
dns() { host_input || return; run nslookup "$host" || msg 'Check DNS resolver settings and connectivity.'; run dig +time=2 +tries=1 "$host"; msg 'Inspect DNS status: NXDOMAIN means name not found; SERVFAIL may indicate resolver trouble.'; }
config() { run ip addr; run ip route; run ifconfig -a; }
ports() { run ss -tuln; run netstat -tuln; host_input || return; read -rp 'TCP port: ' port; [[ "$port" =~ ^[0-9]{1,5}$ ]] && (( 10#$port >= 1 && 10#$port <= 65535 )) || { msg 'Invalid port'; return; }; run nc -vz -w 3 "$host" "$port" || msg 'Check service status, routing and firewall rules.'; }
firewall() { run sudo iptables -S; run sudo nft list ruleset; }
while true; do
cat <<'MENU'

NETWORK TROUBLESHOOTING TOOLKIT
1. Connectivity and traceroute
2. DNS diagnostics
3. IP configuration and routing
4. Port diagnostics
5. Firewall inspection
6. View diagnostic report
7. Exit
MENU
read -rp 'Select: ' choice || break
case "$choice" in
1) connectivity;; 2) dns;; 3) config;; 4) ports;; 5) firewall;; 6) cat "$LOG";; 7) msg "Report saved: $LOG"; break;; *) msg 'Invalid option';; esac
done
