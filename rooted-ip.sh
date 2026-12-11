#!/data/data/com.termux/files/usr/bin/bash
# STRANGER - Rooted System-Wide Tor IP Rotator for Termux
# Made by SRTANGER from KITTENSECTEAM
# Usage: bash rooted-ip.sh [seconds]   (default 6)
# Requires: rooted phone (Magisk/KernelSU) with Termux root permission

INTERVAL=${1:-6}
G='\033[1;32m'; B='\033[1;34m'; R='\033[1;31m'; C='\033[1;36m'; N='\033[0m'
DIR="$HOME/.tor-rotator"
TORRC="$DIR/torrc-root"
LOG="$DIR/tor-root.log"
RULES="$DIR/rules.sh"
TOR_UID=$(id -u)

# ---------- Banner ----------
clear
echo -e "$R"
cat <<'EOF'
 ____ _____ ____      _    _   _  ____ _____ ____
/ ___|_   _|  _ \    / \  | \ | |/ ___| ____|  _ \
\___ \ | | | |_) |  / _ \ |  \| | |  _|  _| | |_) |
 ___) || | |  _ <  / ___ \| |\  | |_| | |___|  _ <
|____/ |_| |_| \_\/_/   \_\_| \_|\____|_____|_| \_\
EOF
echo -e "$N"
echo -e "${C}This tool is made by SRTANGER from KITTENSECTEAM.${N}\n"

# ---------- Root check ----------
SU=$(command -v su)
if [ -z "$SU" ]; then
  for p in /system/bin/su /system/xbin/su /sbin/su /debug_ramdisk/su; do
    [ -x "$p" ] && SU="$p" && break
  done
fi
if [ -z "$SU" ]; then
  echo -e "${R}[!] Root not found. This script needs a rooted phone. Use ip.sh instead.${N}"
  exit 1
fi
echo -e "${G}[+] Requesting root access (allow it in the popup)...${N}"
if [ "$($SU -c 'id -u' 2>/dev/null)" != "0" ]; then
  echo -e "${R}[!] Root access was denied. Grant Termux root permission and try again.${N}"
  exit 1
fi
echo -e "${G}[+] Root access granted${N}\n"

# ---------- Auto-install ----------
need=()
command -v tor          >/dev/null || need+=(tor)
command -v curl         >/dev/null || need+=(curl)
command -v proxychains4 >/dev/null || need+=(proxychains-ng)
command -v pkill        >/dev/null || need+=(procps)

if [ ${#need[@]} -gt 0 ]; then
  echo -e "${G}[+] Installing required packages: ${need[*]}${N}"
  apt-get update -y >/dev/null 2>&1
  pkg install -y "${need[@]}" || {
    echo -e "${R}[!] Install failed. Check your internet connection and try again.${N}"
    exit 1
  }
  echo -e "${G}[+] All packages installed${N}\n"
fi

# ---------- Tor config ----------
mkdir -p "$DIR"
PASS=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
HASH=$(tor --hash-password "$PASS" | tail -n 1)

cat > "$TORRC" <<EOF
SocksPort 9050
ControlPort 9051
HashedControlPassword $HASH
TransPort 9040
DNSPort 5353
AutomapHostsOnResolve 1
VirtualAddrNetworkIPv4 10.192.0.0/10
DataDirectory $DIR/data-root
EOF

# ---------- Firewall rules (run as root) ----------
cat > "$RULES" <<'RULES_EOF'
#!/system/bin/sh
ACTION="$1"
TUID="$2"

if iptables -w -L -n >/dev/null 2>&1; then W="-w"; else W=""; fi
ipt()  { iptables  $W "$@"; }
ip6t() { ip6tables $W "$@"; }

stop_rules() {
  ipt  -t nat -D OUTPUT -j STRANGER_NAT    2>/dev/null
  ipt  -D OUTPUT -j STRANGER_FILTER        2>/dev/null
  ip6t -D OUTPUT -j STRANGER_FILTER        2>/dev/null
  ipt  -t nat -F STRANGER_NAT              2>/dev/null
  ipt  -t nat -X STRANGER_NAT              2>/dev/null
  ipt  -F STRANGER_FILTER                  2>/dev/null
  ipt  -X STRANGER_FILTER                  2>/dev/null
  ip6t -F STRANGER_FILTER                  2>/dev/null
  ip6t -X STRANGER_FILTER                  2>/dev/null
  return 0
}

start_rules() {
  stop_rules

  # NAT: send all TCP and DNS through Tor's transparent ports
  ipt -t nat -N STRANGER_NAT || return 1
  ipt -t nat -A STRANGER_NAT -m owner --uid-owner "$TUID" -j RETURN || return 1
  ipt -t nat -A STRANGER_NAT -d 127.0.0.0/8    -j RETURN
  ipt -t nat -A STRANGER_NAT -d 192.168.0.0/16 -j RETURN
  ipt -t nat -A STRANGER_NAT -d 172.16.0.0/12  -j RETURN
  ipt -t nat -A STRANGER_NAT -p udp --dport 53 -j REDIRECT --to-ports 5353 || return 1
  ipt -t nat -A STRANGER_NAT -p tcp --syn      -j REDIRECT --to-ports 9040 || return 1
  ipt -t nat -I OUTPUT 1 -j STRANGER_NAT || return 1

  # Filter: block everything that is not Tor (stops leaks, acts as kill switch)
  ipt -N STRANGER_FILTER || return 1
  ipt -A STRANGER_FILTER -o lo -j ACCEPT
  ipt -A STRANGER_FILTER -m owner --uid-owner "$TUID" -j ACCEPT
  ipt -A STRANGER_FILTER -d 192.168.0.0/16 -j ACCEPT
  ipt -A STRANGER_FILTER -d 172.16.0.0/12  -j ACCEPT
  ipt -A STRANGER_FILTER -j REJECT
  ipt -I OUTPUT 1 -j STRANGER_FILTER || return 1

  # IPv6: Tor transparent mode is IPv4 only, so block IPv6 leaks
  ip6t -N STRANGER_FILTER 2>/dev/null
  ip6t -A STRANGER_FILTER -o lo -j ACCEPT
  ip6t -A STRANGER_FILTER -m owner --uid-owner "$TUID" -j ACCEPT
  ip6t -A STRANGER_FILTER -j REJECT
  ip6t -I OUTPUT 1 -j STRANGER_FILTER
  return 0
}

case "$ACTION" in
  start) start_rules || { stop_rules; exit 1; } ;;
  stop)  stop_rules ;;
  *)     echo "usage: rules.sh start|stop <uid>"; exit 2 ;;
esac
RULES_EOF

# ---------- Cleanup ----------
CLEANED=0
cleanup() {
  [ "$CLEANED" = "1" ] && return
  CLEANED=1
  echo -e "\n${R}[-] Removing firewall rules...${N}"
  [ -f "$RULES" ] && $SU -c "sh $RULES stop $TOR_UID" >/dev/null 2>&1
  echo -e "${R}[-] Stopping Tor...${N}"
  kill "$TOR_PID" 2>/dev/null
  command -v termux-wake-unlock >/dev/null && termux-wake-unlock
  echo -e "${G}[+] Normal internet restored.${N}"
}
trap 'cleanup; exit 0' INT TERM
trap cleanup EXIT

# ---------- Start Tor ----------
pkill -x tor 2>/dev/null
sleep 1
tor -f "$TORRC" > "$LOG" 2>&1 &
TOR_PID=$!

command -v termux-wake-lock >/dev/null && termux-wake-lock

echo -e "${G}[+] Starting Tor, please wait...${N}"
for i in $(seq 1 120); do
  grep -q "Bootstrapped 100%" "$LOG" && break
  sleep 1
done
if ! grep -q "Bootstrapped 100%" "$LOG"; then
  echo -e "${R}[!] Tor did not start. See $LOG${N}"
  exit 1
fi
echo -e "${G}[+] Tor ready${N}"

# ---------- Apply system-wide routing ----------
echo -e "${G}[+] Applying system-wide Tor routing...${N}"
if ! $SU -c "sh $RULES start $TOR_UID"; then
  echo -e "${R}[!] Failed to apply firewall rules (your kernel may lack iptables owner/REDIRECT support).${N}"
  exit 1
fi
echo -e "${G}[+] All phone traffic (Wi-Fi + mobile data) now goes through Tor${N}"
echo -e "${B}[i] Tip: set Android Private DNS to Off, otherwise DNS may fail${N}"
echo -e "${B}[i] Commands run inside Termux bypass Tor; use: proxychains4 <command>${N}\n"

new_identity() {
  exec 3<>/dev/tcp/127.0.0.1/9051 || return
  printf 'AUTHENTICATE "%s"\r\nSIGNAL NEWNYM\r\nQUIT\r\n' "$PASS" >&3
  cat <&3 >/dev/null
  exec 3>&-
}

get_ip() {
  # Runs as root, so this request takes the same path as normal phone traffic
  $SU -c "LD_LIBRARY_PATH=$PREFIX/lib $PREFIX/bin/curl -s --max-time 20 --cacert $PREFIX/etc/tls/cert.pem https://api.ipify.org" 2>/dev/null
}

# ---------- Main loop ----------
while true; do
  echo -e "${G}[+] Restarting Tor for new IP...${N}"
  new_identity
  IP=$(get_ip)
  echo -e "${B}[+] Current IP:${N}"
  if [ -n "$IP" ]; then
    echo -e "${R}${IP}${N}"
  else
    echo -e "${R}failed, retrying...${N}"
  fi
  sleep "$INTERVAL"
done
