#!/usr/bin/env bash
# Step 4 (Kali) - Simulate an AD1 outage with a SYN flood, then check AD2.
#
# LAB ONLY. Run exclusively inside the isolated stage.com lab.
# Never point this at a network you do not own.
#
# Alternative (cleaner): power off the AD1 VM from VirtualBox.
# Then, on a Windows client:  .\14-tests-validation.ps1 -Test HaFailover
set -euo pipefail

AD1=192.168.50.10
AD2=192.168.50.11
DURATION=${1:-60}

read -rp "Flood AD1 ($AD1) for ${DURATION}s inside the LAB? [y/N] " ok
[[ "$ok" == "y" ]] || { echo "Aborted."; exit 0; }

echo "[*] SYN flood on Kerberos (88) and LDAP (389)"
sudo timeout "$DURATION" hping3 -S --flood -p 88  "$AD1" >/dev/null 2>&1 &
sudo timeout "$DURATION" hping3 -S --flood -p 389 "$AD1" >/dev/null 2>&1 &

sleep 10
echo "[*] Is AD2 answering AD services?"
nmap -p 53,88,389,445 "$AD2"
dig @"$AD2" stage.com +short

wait
echo "[+] Flood stopped. Verify on a client: nltest /dsgetdc:stage.com"
