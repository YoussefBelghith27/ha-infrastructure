<#
.SYNOPSIS
    Optional - VPN with the Windows Server RRAS role (alternative to OpenVPN on OPNsense).
.DESCRIPTION
    Supports IKEv2 (recommended: native on Windows 10/11, uses AD accounts),
    L2TP/IPsec and SSTP. VPN clients get an address from 192.168.100.1-50.
    The main design uses OpenVPN on OPNsense - see docs/opnsense-config.md.
.NOTES
    Run on: a member server (or AD2 in a lab), as domain admin.
#>

Install-WindowsFeature RemoteAccess, RSAT-RemoteAccess -IncludeManagementTools -IncludeAllSubFeature
Install-WindowsFeature Routing -IncludeManagementTools

Install-RemoteAccess -VpnType VPN

Set-RemoteAccessIPConfig `
    -IPv4AddressAssignment  StaticPool `
    -IPv4StaticAddressRange "192.168.100.1", "192.168.100.50"

Start-Service RemoteAccess
Set-Service   RemoteAccess -StartupType Automatic

New-NetFirewallRule -DisplayName "VPN IKEv2" -Direction Inbound -Protocol UDP -LocalPort 500, 4500 -Action Allow
New-NetFirewallRule -DisplayName "VPN L2TP"  -Direction Inbound -Protocol UDP -LocalPort 1701      -Action Allow
New-NetFirewallRule -DisplayName "VPN SSTP"  -Direction Inbound -Protocol TCP -LocalPort 443       -Action Allow
