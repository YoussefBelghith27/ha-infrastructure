# Architecture

## Topology

```mermaid
flowchart TB
    NET((Internet))
    FW["OPNsense Firewall<br/>Inter-VLAN routing · NAT · OpenVPN · Suricata IDS/IPS"]
    SW["Layer 2 Switch<br/>802.1Q trunk"]

    NET --- FW
    FW ==>|"Trunk 802.1Q"| SW

    subgraph V10["VLAN 10 · Direction · 192.168.10.0/24"]
        PCDIR["PC-DIR-01<br/>Windows 10"]
    end
    subgraph V20["VLAN 20 · Informatique · 192.168.20.0/24"]
        PCIT["PC-IT-01<br/>Windows 10"]
    end
    subgraph V30["VLAN 30 · RH · 192.168.30.0/24"]
        PCRH["PC-RH-01<br/>Windows 10"]
    end
    subgraph V40["VLAN 40 · Commercial · 192.168.40.0/24"]
        PCCOM["PC-COM-01<br/>Windows 10"]
    end
    subgraph V50["VLAN 50 · Serveurs · 192.168.50.0/24"]
        AD1["AD1 · PDC<br/>192.168.50.10<br/>AD DS · DNS · DHCP (active)"]
        AD2["AD2 · Replica DC<br/>192.168.50.11<br/>AD DS · DNS · DHCP (standby)"]
        AD1 <-->|"AD replication<br/>DHCP failover"| AD2
    end
    subgraph V99["VLAN 99 · Management · 192.168.99.0/24"]
        KALI["Kali Linux<br/>192.168.99.10"]
    end

    SW --- V10 & V20 & V30 & V40 & V50 & V99
```

The original diagram is in [`images/topologie.png`](images/topologie.png).
Note: the PNG labels VLAN 99 as `192.168.89.0/24` in one place. The correct
subnet is **192.168.99.0/24**, as used everywhere else.

## Virtualization

| Layer | Tool | Role |
|---|---|---|
| Hypervisor | Oracle VirtualBox 7.x | Hosts the 8 VMs |
| Network emulation | EVE-NG Community | VLAN 802.1Q topology, packet capture |
| Host | Windows 11 Pro, i7 8C/16T, 32 GB RAM, 512 GB SSD | 24 GB allocated to VMs |

## IP plan and VLANs

| VLAN | Name | Network | Gateway (OPNsense) | Addressing |
|---|---|---|---|---|
| 10 | Direction | 192.168.10.0/24 | 192.168.10.1 | DHCP .100–.150 |
| 20 | Informatique | 192.168.20.0/24 | 192.168.20.1 | DHCP .100–.200 |
| 30 | RH | 192.168.30.0/24 | 192.168.30.1 | DHCP |
| 40 | Commercial | 192.168.40.0/24 | 192.168.40.1 | DHCP |
| 50 | Serveurs | 192.168.50.0/24 | 192.168.50.1 | Static: AD1 .10, AD2 .11 |
| 99 | Management | 192.168.99.0/24 | 192.168.99.1 | Kali static .10 |
| — | VPN clients | 192.168.100.0/24 | — | Pool .1–.50 |

## VM inventory

| VM | OS | Role | IP | vCPU | RAM |
|---|---|---|---|---|---|
| AD1 | Windows Server 2025 | PDC · DNS · DHCP active · all FSMO roles | 192.168.50.10 | 2 | 4 GB |
| AD2 | Windows Server 2025 | Additional DC · DNS · DHCP hot standby | 192.168.50.11 | 2 | 4 GB |
| OPNsense | FreeBSD (OPNsense 24.x) | Firewall · router · VPN · IDS | 192.168.x.1 | 1 | 2 GB |
| PC-DIR-01 | Windows 10 22H2 | Direction client | DHCP | 1 | 2 GB |
| PC-IT-01 | Windows 10 22H2 | IT client | DHCP | 1 | 2 GB |
| PC-RH-01 | Windows 10 22H2 | HR client | DHCP | 1 | 2 GB |
| PC-COM-01 | Windows 10 22H2 | Sales client | DHCP | 1 | 2 GB |
| Kali | Kali Linux 2024.x | Security testing | 192.168.99.10 | 1 | 2 GB |

## Inter-VLAN security matrix (OPNsense)

| Source → Dest. | Direction | IT | RH | Commercial | Serveurs | Internet |
|---|---|---|---|---|---|---|
| **Direction (10)** | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Informatique (20)** | ⚠️ | ✅ | ⚠️ | ⚠️ | ✅ | ✅ |
| **RH (30)** | ❌ | ❌ | ✅ | ❌ | ⚠️ | ✅ |
| **Commercial (40)** | ❌ | ❌ | ❌ | ✅ | ⚠️ | ✅ |
| **Kali / Mgmt (99)** | ⚠️ | ⚠️ | ⚠️ | ⚠️ | ⚠️ | ❌ |

✅ allowed · ❌ blocked · ⚠️ limited to AD ports (DNS 53, Kerberos 88, LDAP 389/636, GC 3268)

## Active Directory design

```
stage.com
└── STAGE_ENTREPRISE
    ├── Direction       ── Utilisateurs · Ordinateurs
    ├── Informatique    ── Utilisateurs · Ordinateurs · Serveurs
    ├── RH              ── Utilisateurs · Ordinateurs
    ├── Commercial      ── Utilisateurs · Ordinateurs
    └── Groupes         ── GRP_Direction · GRP_Informatique · GRP_RH · GRP_Commercial
```

### GPOs

| GPO | Linked to | Main settings |
|---|---|---|
| GPO_Securite_Globale | stage.com (root) | 12-char passwords, complexity, history 10, 90-day max age, lockout 5 tries / 30 min, 100 MB security log |
| GPO_Direction | OU=Direction | Custom wallpaper, password-protected screensaver after 10 min |
| GPO_Informatique | OU=Informatique | regedit, cmd, PowerShell and RDP allowed |
| GPO_RH | OU=RH | All removable storage blocked, forced wallpaper |
| GPO_Commercial | OU=Commercial | Control Panel and cmd blocked |
| GPO_Fond_Ecran | STAGE_ENTREPRISE | Common wallpaper, NTP synced to AD1 (Kerberos) |

## High availability: how it works

| Service | Mechanism | Failover |
|---|---|---|
| Authentication (Kerberos/LDAP) | Multi-master AD replication AD1 ↔ AD2 | Clients find AD2 through DNS SRV records |
| DNS | AD-integrated zones, replication scope Forest | Clients have AD1 + AD2 as DNS servers |
| DHCP | Failover, Hot Standby mode, shared lease table | AD2 takes over after `StateSwitchInterval` (15 min) |
| Time | NTP → AD1 (PDC emulator) | — |

Measured failover time in the lab: **about 3 minutes** for authentication and DNS after AD1 was powered off.
