<#
.SYNOPSIS
    Shared variables for every script in this folder.
.DESCRIPTION
    Dot-source this file at the top of each script:  . "$PSScriptRoot\00-config.ps1"
    Edit the values here once; every script picks them up.
    No password is stored here: scripts ask for secrets at run time.
#>

# --- Domain --------------------------------------------------------------
$DomainName     = "stage.com"
$DomainNetbios  = "STAGE"
$DomainDN       = "DC=stage,DC=com"
$BaseOU         = "OU=STAGE_ENTREPRISE,$DomainDN"

# --- Domain controllers (VLAN 50 - Serveurs) ----------------------------
$AD1_Name       = "AD1"
$AD1_IP         = "192.168.50.10"
$AD2_Name       = "AD2"
$AD2_IP         = "192.168.50.11"
$ServerGateway  = "192.168.50.1"     # OPNsense, VLAN 50 interface
$PrefixLength   = 24
$InterfaceAlias = "Ethernet"

# --- AD database paths --------------------------------------------------
$NtdsPath       = "C:\Windows\NTDS"
$SysvolPath     = "C:\Windows\SYSVOL"

# --- Departments / VLANs ------------------------------------------------
# Each department = 1 VLAN, 1 DHCP scope, 1 OU, 1 security group, 1 GPO
$Departments = @(
    @{ Name = "Direction";    Vlan = 10; Net = "192.168.10.0"; Start = "192.168.10.100"; End = "192.168.10.150"; Gw = "192.168.10.1"; Group = "GRP_Direction" }
    @{ Name = "Informatique"; Vlan = 20; Net = "192.168.20.0"; Start = "192.168.20.100"; End = "192.168.20.200"; Gw = "192.168.20.1"; Group = "GRP_Informatique" }
    @{ Name = "RH";           Vlan = 30; Net = "192.168.30.0"; Start = "192.168.30.100"; End = "192.168.30.150"; Gw = "192.168.30.1"; Group = "GRP_RH" }
    @{ Name = "Commercial";   Vlan = 40; Net = "192.168.40.0"; Start = "192.168.40.100"; End = "192.168.40.150"; Gw = "192.168.40.1"; Group = "GRP_Commercial" }
)

# --- DNS forwarders -----------------------------------------------------
$DnsForwarders  = @("8.8.8.8", "1.1.1.1")

# --- Helper: ask for a password without echoing it ----------------------
function Read-Secret([string]$Prompt) {
    Read-Host -Prompt $Prompt -AsSecureString
}
