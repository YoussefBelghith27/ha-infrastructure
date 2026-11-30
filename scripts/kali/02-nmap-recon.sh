#!/usr/bin/env bash
# Step 2 (Kali) - Network reconnaissance of the AD servers.
# Expected on AD1 from VLAN 99:
#   53 DNS, 88 Kerberos, 389 LDAP, 636 LDAPS, 3268 GC  -> open
#   445 SMB, 3389 RDP                                  -> filtered (OPNsense rules)
set -euo pipefail

TARGET=${1:-192.168.50.10}
OUT=${2:-./results}
mkdir -p "$OUT"

echo "[*] Host discovery on the servers VLAN"
nmap -sn 192.168.50.0/24 -oN "$OUT/01-discovery.txt"

echo "[*] Full TCP scan with versions + default scripts on $TARGET (takes a while)"
sudo nmap -sV -sC -p- "$TARGET" -oN "$OUT/02-full-scan.txt"

echo "[*] AD critical ports only"
nmap -p 53,88,389,445,636,3268,3389 "$TARGET" -oN "$OUT/03-ad-ports.txt"

echo "[*] SMB checks"
nmap --script smb-security-mode  -p445 "$TARGET" -oN "$OUT/04-smb-security.txt"
nmap --script smb-enum-shares    -p445 "$TARGET" -oN "$OUT/05-smb-shares.txt"
nmap --script smb-vuln-ms17-010  -p445 "$TARGET" -oN "$OUT/06-ms17-010.txt"

echo "[+] Results in $OUT/"
