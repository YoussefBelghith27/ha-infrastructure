<#
.SYNOPSIS
    Step 8 - DHCP failover AD1 (active) -> AD2 (hot standby) for the 4 scopes.
.NOTES
    Run on: AD1, once AD2 has the DHCP role.
    If AD1 fails, AD2 takes over after StateSwitchInterval (15 min).
    Leases are kept: AD2 holds a synchronized copy of the lease table.
#>
. "$PSScriptRoot\00-config.ps1"

Add-DhcpServerInDC -DnsName "ad2.$DomainName" -IPAddress $AD2_IP

# Shared secret that encrypts AD1 <-> AD2 failover messages (asked at run time)
$secure = Read-Secret "DHCP failover shared secret"
$secret = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
            [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))

Add-DhcpServerv4Failover `
    -Name                "AD1-AD2-Failover" `
    -PartnerServer       "ad2.$DomainName" `
    -ScopeId             ($Departments | ForEach-Object { $_.Net }) `
    -Mode                HotStandby `
    -ServerRole          Active `
    -AutoStateTransition $true `
    -MaxClientLeadTime   "01:00:00" `
    -StateSwitchInterval "00:15:00" `
    -SharedSecret        $secret

Remove-Variable secret
Get-DhcpServerv4Failover
