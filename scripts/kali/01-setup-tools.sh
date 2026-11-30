#!/usr/bin/env bash
# Step 1 (Kali) - Check connectivity and install the security toolset.
# Run as a sudo-capable user on Kali (VLAN 99 - 192.168.99.10).
set -euo pipefail

AD1=192.168.50.10
AD2=192.168.50.11
GW=192.168.99.1

echo "[*] Connectivity checks"
for ip in "$GW" "$AD1" "$AD2"; do
  if ping -c 2 -W 2 "$ip" >/dev/null; then echo "  [OK] $ip"; else echo "  [KO] $ip"; fi
done

echo "[*] Installing tools"
sudo apt update && sudo apt upgrade -y
sudo apt install -y nmap wireshark tshark hping3          # scan, capture, packet crafting
sudo apt install -y smbclient enum4linux ldap-utils       # SMB / AD enumeration, LDAP queries
sudo apt install -y netcat-openbsd tcpdump net-tools dnsutils

echo "[+] Done"
