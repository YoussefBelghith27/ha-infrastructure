# OPNsense configuration

OPNsense is configured through its web GUI. These are the steps used in the lab.

## 1. VLAN interfaces

`Interfaces > Other Types > VLAN`: create VLANs 10, 20, 30, 40, 50, 99 on the LAN
parent interface (trunk 802.1Q), then assign each one in `Interfaces > Assignments`.

| Interface | VLAN tag | IPv4 address |
|---|---|---|
| DIRECTION | 10 | 192.168.10.1/24 |
| INFORMATIQUE | 20 | 192.168.20.1/24 |
| RH | 30 | 192.168.30.1/24 |
| COMMERCIAL | 40 | 192.168.40.1/24 |
| SERVEURS | 50 | 192.168.50.1/24 |
| MGMT | 99 | 192.168.99.1/24 |

## 2. DHCP relay

The DHCP server runs on AD1/AD2, not on OPNsense.
`Services > DHCPv4 > Relay`: enable on VLANs 10, 20, 30, 40, 99,
destination servers `192.168.50.10, 192.168.50.11`.

## 3. Firewall rules (summary)

Apply the [security matrix](architecture.md#inter-vlan-security-matrix-opnsense).
Create an alias `AD_PORTS` = `53, 88, 389, 636, 3268, 464, 135, 49152-65535`
(the RPC dynamic range is needed for domain joins and GPOs).

| Interface | Action | Source | Destination | Ports |
|---|---|---|---|---|
| DIRECTION | Pass | DIRECTION net | any | any |
| INFORMATIQUE | Pass | INFORMATIQUE net | SERVEURS net, INFORMATIQUE net | any |
| INFORMATIQUE | Pass | INFORMATIQUE net | DIRECTION, RH, COMMERCIAL nets | AD_PORTS |
| RH | Pass | RH net | SERVEURS net | AD_PORTS |
| COMMERCIAL | Pass | COMMERCIAL net | SERVEURS net | AD_PORTS |
| MGMT | Pass | MGMT net | RFC1918 | AD_PORTS |
| MGMT | Block | MGMT net | any (Internet) | any |
| RH, COMMERCIAL | Block | net | other department nets | any |
| all LAN | Pass | net | any (Internet) | any, except MGMT |

## 4. NAT

`Firewall > NAT > Outbound`: automatic outbound NAT for all VLANs except MGMT.

## 5. OpenVPN remote access

| Step | Menu | Setting |
|---|---|---|
| 1 | System > Trust > Authorities | Internal CA: RSA 4096, SHA512, 10 years |
| 2 | System > Trust > Certificates | Server certificate signed by the CA |
| 3 | VPN > OpenVPN > Servers | UDP 1194, TLS 1.3, AES-256-GCM, tunnel 192.168.100.0/24 |
| 4 | Firewall > Rules > WAN | Allow UDP 1194 |
| 5 | System > Access > Users | VPN users with a client certificate + password |

Authentication = client certificate **and** password (two factors).

## 6. IDS/IPS

`Services > Intrusion Detection`: enable Suricata on WAN and the VLAN interfaces,
download the ET Open rule sets, start in IDS mode then switch to IPS.
