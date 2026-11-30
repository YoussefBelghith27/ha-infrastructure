# High-Availability Active Directory Infrastructure

> **Internship project (stage de perfectionnement), Tunisie Telecom, Kasbah Telecommunications Complex**
> Direction Centrale des Opérations et de la Maintenance des Réseaux, 2025–2026

A complete, segmented and secured enterprise network built in a virtual lab:
two **Windows Server 2025** domain controllers in high availability, **802.1Q VLANs**
per department behind an **OPNsense** firewall, **DHCP failover**, AD-integrated **DNS**,
**6 GPOs**, **OpenVPN** remote access and full **PowerShell automation**, validated
with security tests from **Kali Linux**.

![Windows Server 2025](https://img.shields.io/badge/Windows%20Server-2025-0078D6?logo=windows&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%207-5391FE?logo=powershell&logoColor=white)
![OPNsense](https://img.shields.io/badge/OPNsense-24.x-D94F00?logo=opnsense&logoColor=white)
![Kali Linux](https://img.shields.io/badge/Kali%20Linux-2024-557C94?logo=kalilinux&logoColor=white)
![VirtualBox](https://img.shields.io/badge/VirtualBox-7.x-183A61?logo=virtualbox&logoColor=white)
![EVE-NG](https://img.shields.io/badge/EVE--NG-Community-2E8B57)

---

## Table of contents
- [Architecture](#architecture)
- [Key features](#key-features)
- [Repository structure](#repository-structure)
- [Deployment guide](#deployment-guide)
- [Tests and results](#tests-and-results)
- [Skills demonstrated](#skills-demonstrated)
- [Résumé en français](#-résumé-en-français)

---

## Architecture

![Topology](docs/images/topologie.png)

| VLAN | Department | Network | Hosts |
|---|---|---|---|
| 10 | Direction | 192.168.10.0/24 | PC-DIR-01 |
| 20 | Informatique (IT) | 192.168.20.0/24 | PC-IT-01 |
| 30 | RH (HR) | 192.168.30.0/24 | PC-RH-01 |
| 40 | Commercial (Sales) | 192.168.40.0/24 | PC-COM-01 |
| 50 | Serveurs | 192.168.50.0/24 | **AD1** .10 (PDC) · **AD2** .11 (replica) |
| 99 | Management | 192.168.99.0/24 | Kali Linux .10 |

**8 VMs** on Oracle VirtualBox, with the topology emulated in EVE-NG.
Full details: IP plan, VM inventory, firewall matrix, OU tree and GPOs are in
**[docs/architecture.md](docs/architecture.md)**.

## Key features

| Area | What was built |
|---|---|
| **High availability** | 2 domain controllers with multi-master replication, AD-integrated DNS on both, DHCP failover in Hot Standby. AD2 takes over in about 3 minutes if AD1 goes down. |
| **Segmentation** | 6 VLANs, inter-VLAN routing on OPNsense with a least-privilege access matrix |
| **Perimeter security** | OPNsense: NAT, Suricata IDS/IPS, OpenVPN (TLS 1.3, AES-256-GCM, certificate + password) |
| **Identity & policy** | OU tree per department, 4 security groups, 6 GPOs (password/lockout policy, USB blocking, tool restrictions, NTP) |
| **Automation** | Idempotent PowerShell scripts: forest creation, DC promotion, DNS, DHCP, OUs, CSV user import, GPOs |
| **Security testing** | Nmap recon, SMB checks, Wireshark/tshark capture (DHCP DORA, DNS, LDAP), SYN-flood failover test |

## Repository structure

```
.
├── README.md
├── docs/
│   ├── architecture.md          # IP plan, VMs, firewall matrix, OUs, GPOs, HA design
│   ├── opnsense-config.md       # VLANs, DHCP relay, rules, NAT, OpenVPN, Suricata
│   ├── tests-validation.md      # Test scenarios and results
│   ├── rapport_perfectionnement.pdf   # Full internship report (FR)
│   └── images/topologie.png
├── scripts/
│   ├── windows/                 # PowerShell, run in numeric order
│   │   ├── 00-config.ps1        # Shared variables (edit once)
│   │   ├── 01-ad1-network.ps1
│   │   ├── 02-ad1-promote-forest.ps1
│   │   ├── 03-ad2-network-join.ps1
│   │   ├── 04-ad2-promote-dc.ps1
│   │   ├── 05-verify-replication.ps1
│   │   ├── 06-dns-config.ps1
│   │   ├── 07-dhcp-scopes.ps1
│   │   ├── 08-dhcp-failover.ps1
│   │   ├── 09-ou-groups-structure.ps1
│   │   ├── 10-import-users-csv.ps1
│   │   ├── 11-gpo-deploy.ps1
│   │   ├── 12-client-join-domain.ps1
│   │   ├── 13-vpn-rras-alternative.ps1
│   │   ├── 14-tests-validation.ps1
│   │   └── users.csv            # Sample users (8 accounts, 4 departments)
│   └── kali/                    # Bash, security tests
│       ├── interfaces           # Static IP config for VLAN 99
│       ├── 01-setup-tools.sh
│       ├── 02-nmap-recon.sh
│       ├── 03-traffic-capture.sh
│       └── 04-ha-failover-test.sh
└── simulations/                 # ActivePresenter walkthroughs (coming soon)
```

## Deployment guide

> **Prerequisites:** VirtualBox 7.x (+ EVE-NG for the VLAN topology), Windows Server 2025 and
> Windows 10 ISOs, OPNsense 24.x, Kali Linux. About 24 GB of RAM for all VMs.
> No password is stored in the scripts. They ask for passwords when they run.

| # | Where | Script / action |
|---|---|---|
| 0 | OPNsense | VLANs, DHCP relay, rules, VPN, see [opnsense-config.md](docs/opnsense-config.md) |
| 1 | AD1 | `01-ad1-network.ps1` (static IP, rename, reboot) |
| 2 | AD1 | `02-ad1-promote-forest.ps1` (AD DS + DNS + DHCP, forest `stage.com`) |
| 3 | AD2 | `03-ad2-network-join.ps1 -Phase Network`, then `-Phase Join` |
| 4 | AD2 | `04-ad2-promote-dc.ps1` (second DC, replication starts) |
| 5 | AD1 | `05-verify-replication.ps1` (expect 0 failures) |
| 6 | AD1 | `06-dns-config.ps1` (reverse zones, A records, forwarders) |
| 7 | AD1 | `07-dhcp-scopes.ps1` (one scope per VLAN) |
| 8 | AD1 | `08-dhcp-failover.ps1` (Hot Standby with AD2) |
| 9 | AD1 | `09-ou-groups-structure.ps1` (OUs + groups) |
| 10 | AD1 | `10-import-users-csv.ps1` (users from `users.csv`) |
| 11 | AD1 | `11-gpo-deploy.ps1` (6 GPOs) |
| 12 | Each PC | `12-client-join-domain.ps1 -Department <Direction\|Informatique\|RH\|Commercial>` |
| 13 | Kali | `kali/01…04` (recon, capture, failover test) |
| 14 | Clients / DCs | `14-tests-validation.ps1 -Test <Replication\|DhcpFailover\|Gpo\|HaFailover>` |

```powershell
# On each Windows machine, copy the scripts/windows folder, then:
Set-ExecutionPolicy -Scope Process Bypass
cd .\scripts\windows
.\01-ad1-network.ps1
```

## Tests and results

| Test | Result |
|---|---|
| AD replication AD1 ↔ AD2 | ✅ 0 errors |
| DHCP failover | ✅ lease renewed from AD2 |
| GPO RH (USB blocked) | ✅ access denied |
| Domain join into the right OUs | ✅ |
| HA failover (AD1 powered off) | ✅ AD2 answers after ~3 min |
| DNS failover | ✅ resolved by 192.168.50.11 |
| Nmap: AD ports open, SMB/RDP filtered from Mgmt | ✅ |

Scenarios and expected outputs: **[docs/tests-validation.md](docs/tests-validation.md)**

## Skills demonstrated

`Active Directory` · `AD DS replication` · `FSMO` · `DNS` · `DHCP failover` · `Group Policy` ·
`PowerShell automation` · `VLAN 802.1Q` · `OPNsense` · `Firewall rules` · `OpenVPN` ·
`Suricata IDS/IPS` · `Nmap` · `Wireshark` · `Kali Linux` · `VirtualBox` · `EVE-NG` · `High availability`

---

## 🇫🇷 Résumé en français

**Projet de stage de perfectionnement, Tunisie Telecom (Centre Complexe des Télécommunications de la Kasbah)**

Déploiement d'une infrastructure réseau d'entreprise complète en environnement virtualisé
(VirtualBox + EVE-NG), organisée autour de trois axes :

- **Haute disponibilité** : deux contrôleurs de domaine Windows Server 2025 (AD1 PDC, AD2 réplica),
  DNS intégré AD sur les deux, DHCP en failover Hot Standby. Bascule automatique vers AD2 en moins de 5 minutes.
- **Sécurité** : segmentation en 6 VLANs 802.1Q, pare-feu OPNsense avec matrice inter-VLANs
  (moindre privilège), IDS/IPS Suricata, VPN OpenVPN (TLS 1.3, AES-256-GCM), 6 GPOs
  (politique de mots de passe, blocage USB pour les RH, restrictions pour le Commercial).
- **Automatisation** : scripts PowerShell idempotents (forêt, promotion des DC, DNS, DHCP,
  OUs, import des utilisateurs depuis un CSV, GPOs).

Les tests depuis Kali Linux (Nmap, Wireshark, simulation de panne) valident la robustesse de l'ensemble.
📄 Rapport complet : [docs/rapport_perfectionnement.pdf](docs/rapport_perfectionnement.pdf)

---

**Author:** Youssef Belghith, RSI student, ISET Nabeul ·
**Supervisor:** Mr Ghazi Oueslati (Tunisie Telecom)

> ⚠️ Lab environment. The Kali scripts (scans, SYN flood) must only be run on infrastructure you own.
