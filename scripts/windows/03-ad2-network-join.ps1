<#
.SYNOPSIS
    Step 3 - Static IP, rename and domain join for AD2 (Backup Domain Controller).
.NOTES
    Run on: AD2, as local Administrator. Run it in two passes:
      .\03-ad2-network-join.ps1 -Phase Network   # sets IP, renames, reboots
      .\03-ad2-network-join.ps1 -Phase Join      # joins stage.com, reboots
    AD1 must be up: AD2 resolves stage.com through AD1's DNS.
#>
param(
    [ValidateSet("Network", "Join")]
    [string]$Phase = "Network"
)
. "$PSScriptRoot\00-config.ps1"

if ($Phase -eq "Network") {
    New-NetIPAddress `
        -InterfaceAlias $InterfaceAlias `
        -IPAddress      $AD2_IP `
        -PrefixLength   $PrefixLength `
        -DefaultGateway $ServerGateway

    # Primary DNS MUST be AD1, otherwise the domain join fails
    Set-DnsClientServerAddress `
        -InterfaceAlias  $InterfaceAlias `
        -ServerAddresses ($AD1_IP, $AD2_IP)

    Rename-Computer -NewName $AD2_Name -Restart
}
else {
    $cred = Get-Credential -Message "Domain admin (STAGE\Administrateur)"
    Add-Computer -DomainName $DomainName -Credential $cred -Restart
}
