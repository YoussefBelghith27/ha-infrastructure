<#
.SYNOPSIS
    Step 7 - Authorize DHCP on AD1 and create one scope per department VLAN.
.NOTES
    Run on: AD1. OPNsense must relay DHCP (DHCP relay -> 192.168.50.10/.11)
    on each VLAN interface so clients reach the server.
#>
. "$PSScriptRoot\00-config.ps1"

# A DHCP server must be authorized in AD before it can lease addresses
Add-DhcpServerInDC -DnsName "ad1.$DomainName" -IPAddress $AD1_IP

foreach ($d in $Departments) {
    Add-DhcpServerv4Scope `
        -Name       "VLAN$($d.Vlan)-$($d.Name)" `
        -StartRange $d.Start `
        -EndRange   $d.End `
        -SubnetMask 255.255.255.0 `
        -State      Active

    Set-DhcpServerv4OptionValue `
        -ScopeId   $d.Net `
        -DnsServer $AD1_IP, $AD2_IP `
        -DnsDomain $DomainName `
        -Router    $d.Gw
}

Get-DhcpServerv4Scope
