<#
.SYNOPSIS
    Step 12 - Join a Windows 10 client to stage.com in its department's OU.
.PARAMETER Department
    Direction | Informatique | RH | Commercial
.EXAMPLE
    .\12-client-join-domain.ps1 -Department RH
.NOTES
    Run on: each client PC (PC-DIR-01, PC-IT-01, PC-RH-01, PC-COM-01),
    as local admin. Placing the PC directly in OU=Ordinateurs of its
    department makes the right GPO apply at the first reboot.
    After reboot, log in as STAGE\<samAccountName>.
#>
param(
    [Parameter(Mandatory)]
    [ValidateSet("Direction", "Informatique", "RH", "Commercial")]
    [string]$Department
)
. "$PSScriptRoot\00-config.ps1"

# The join relies on AD DNS to resolve stage.com
Set-DnsClientServerAddress -InterfaceAlias $InterfaceAlias -ServerAddresses ($AD1_IP, $AD2_IP)

if (-not (Test-NetConnection -ComputerName $AD1_IP -Port 53).TcpTestSucceeded) {
    throw "AD1 DNS (port 53) unreachable - check VLAN / OPNsense rules"
}
Resolve-DnsName $DomainName -Server $AD1_IP

$cred = Get-Credential -Message "Domain admin (STAGE\Administrateur)"
Add-Computer -DomainName $DomainName -Credential $cred `
    -OUPath "OU=Ordinateurs,OU=$Department,$BaseOU" -Restart

<# After reboot, verify with:
    (Get-WmiObject Win32_ComputerSystem).Domain
    gpresult /R
    gpupdate /force
#>
