# Tests and validation

All security tests run from Kali Linux (VLAN 99, 192.168.99.10).
Windows tests use [`scripts/windows/14-tests-validation.ps1`](../scripts/windows/14-tests-validation.ps1).

## Results

| Test | Description | Result | Status |
|---|---|---|---|
| AD replication | AD2 synchronized with AD1 (`repadmin /replsummary`) | 0 errors | ✅ |
| DHCP failover | AD2 leases when AD1 DHCP is stopped | Lease renewed from .50.11 | ✅ |
| GPO RH | USB storage blocked on PC-RH-01 | Access denied | ✅ |
| GPO IT | regedit available on PC-IT-01 | Opens | ✅ |
| Domain join | PCs placed in the right OU | stage.com | ✅ |
| HA failover | AD2 answers after AD1 is powered off | ~3 min | ✅ |
| DNS failover | Resolution through AD2 after the outage | 192.168.50.11 | ✅ |
| Nmap scan | AD ports open, SMB/RDP filtered from Mgmt | 7 ports checked | ✅ |

## Expected AD ports on AD1 (seen from VLAN 99)

| Port | Service | Expected |
|---|---|---|
| 53/tcp | DNS | open |
| 88/tcp | Kerberos | open |
| 389/tcp | LDAP | open |
| 636/tcp | LDAPS | open |
| 3268/tcp | Global Catalog | open |
| 445/tcp | SMB | filtered |
| 3389/tcp | RDP | filtered |

## HA failover scenario

1. **Before**: `netdom query fsmo` shows AD1 for all roles, `nltest /dsgetdc:stage.com` returns AD1.
2. **Outage**: power off AD1 in VirtualBox, or run [`scripts/kali/04-ha-failover-test.sh`](../scripts/kali/04-ha-failover-test.sh) (SYN flood on 88/389, lab only).
3. **After 2–5 min**: on a client, run `.\14-tests-validation.ps1 -Test HaFailover`.
   `nltest` returns AD2, `nslookup` is answered by .50.11, `gpupdate` works and `net user abenali /domain` resolves.

## Traffic analysis

[`scripts/kali/03-traffic-capture.sh`](../scripts/kali/03-traffic-capture.sh) captures:
- **DHCP**: the full DORA exchange (Discover → Offer → Request → Ack) with the options (router, DNS, domain).
- **DNS**: internal `stage.com` lookups and forwarding to 8.8.8.8 / 1.1.1.1.
- **LDAP**: binds and searches against the domain controllers.
