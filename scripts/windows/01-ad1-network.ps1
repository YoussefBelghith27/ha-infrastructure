<#
.SYNOPSIS
    Step 1 - Static IP + rename for AD1 (Primary Domain Controller).
.NOTES
    Run on: AD1 (Windows Server 2025), as local Administrator.
    The machine reboots at the end.
#>
. "$PSScriptRoot\00-config.ps1"

New-NetIPAddress `
    -InterfaceAlias $InterfaceAlias `
    -IPAddress      $AD1_IP `
    -PrefixLength   $PrefixLength `
    -DefaultGateway $ServerGateway

# DNS: itself first (loopback), AD2 second
Set-DnsClientServerAddress `
    -InterfaceAlias  $InterfaceAlias `
    -ServerAddresses ("127.0.0.1", $AD2_IP)

Rename-Computer -NewName $AD1_Name -Restart
