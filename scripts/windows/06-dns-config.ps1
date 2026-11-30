<#
.SYNOPSIS
    Step 6 - AD-integrated DNS: reverse zones, A records, forwarders.
.NOTES
    Run on: AD1. Zones are stored in AD and replicate to AD2 automatically
    (ReplicationScope Forest) - no single point of failure.
#>
. "$PSScriptRoot\00-config.ps1"

# Reverse lookup zones (PTR) - one per VLAN
$reverseNets = @("192.168.50.0/24") + ($Departments | ForEach-Object { "$($_.Net)/24" })
foreach ($net in $reverseNets) {
    Add-DnsServerPrimaryZone -NetworkID $net -ReplicationScope "Forest" -ErrorAction SilentlyContinue
}

# Static A records
Add-DnsServerResourceRecordA -ZoneName $DomainName -Name "ad1" -IPv4Address $AD1_IP
Add-DnsServerResourceRecordA -ZoneName $DomainName -Name "ad2" -IPv4Address $AD2_IP
Add-DnsServerResourceRecordA -ZoneName $DomainName -Name "fw"  -IPv4Address $ServerGateway

# Forwarders for external names
foreach ($fwd in $DnsForwarders) {
    Add-DnsServerForwarder -IPAddress $fwd -PassThru
}

# Checks
Get-DnsServerResourceRecord -ZoneName $DomainName -RRType "A"
Resolve-DnsName "ad1.$DomainName"
Resolve-DnsName "google.com"
