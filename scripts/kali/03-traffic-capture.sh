#!/usr/bin/env bash
# Step 3 (Kali) - Capture DHCP / DNS / LDAP traffic with tshark.
# Open the .pcap files in Wireshark afterwards (filters: dhcp, dns, ldap).
# Usage: ./03-traffic-capture.sh [interface] [duration_seconds]
set -euo pipefail

IFACE=${1:-eth0}
DURATION=${2:-120}
OUT=./captures
mkdir -p "$OUT"

echo "[*] Capturing for ${DURATION}s on $IFACE ..."
sudo tshark -i "$IFACE" -a duration:"$DURATION" -f "port 67 or port 68"   -w "$OUT/dhcp.pcap" &   # DORA
sudo tshark -i "$IFACE" -a duration:"$DURATION" -f "port 53"              -w "$OUT/dns.pcap"  &
sudo tshark -i "$IFACE" -a duration:"$DURATION" -f "port 389 or port 636" -w "$OUT/ldap.pcap" &
wait

echo "[*] DHCP exchanges (Discover / Offer / Request / Ack):"
tshark -r "$OUT/dhcp.pcap" -Y dhcp -T fields -e ip.src -e ip.dst -e dhcp.option.dhcp 2>/dev/null || true

echo "[+] Captures in $OUT/"
