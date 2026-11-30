<#
.SYNOPSIS
    Step 14 - Validation tests: replication, DHCP failover, GPOs, HA failover.
.PARAMETER Test
    Replication | DhcpFailover | Gpo | HaFailover
.EXAMPLE
    .\14-tests-validation.ps1 -Test HaFailover
.NOTES
    Where to run each test:
      Replication  -> AD1 or AD2
      DhcpFailover -> AD1 (stops the DHCP service), then renew on a client
      Gpo          -> a client PC (e.g. PC-RH-01: plug a USB key -> access denied)
      HaFailover   -> a client PC, after powering off the AD1 VM in VirtualBox
#>
param(
    [Parameter(Mandatory)]
    [ValidateSet("Replication", "DhcpFailover", "Gpo", "HaFailover")]
    [string]$Test
)
. "$PSScriptRoot\00-config.ps1"

switch ($Test) {
    "Replication" {
        # Expected: 0 failures
        repadmin /replsummary
        repadmin /showrepl
        dcdiag /test:replications /v
    }
    "DhcpFailover" {
        Get-DhcpServerv4Failover          # State must be "Normal" first
        Stop-Service DHCPServer -Force    # simulate AD1 DHCP failure
        Write-Host "Now on a client:  ipconfig /release ; ipconfig /renew" -ForegroundColor Yellow
        Write-Host "Expected: lease renewed from $AD2_IP" -ForegroundColor Yellow
        Write-Host "Restore with:     Start-Service DHCPServer" -ForegroundColor Yellow
    }
    "Gpo" {
        gpupdate /force
        gpresult /R
        # PC-RH-01  -> GPO_RH listed, USB key refused
        # PC-IT-01  -> regedit opens
    }
    "HaFailover" {
        # Before: power off the AD1 VM, wait 2-5 minutes
        nltest /dsgetdc:$DomainName       # DC returned must be AD2
        nslookup $DomainName              # answered by 192.168.50.11
        gpupdate /force                   # GPOs still applied
        net user abenali /domain          # Kerberos/LDAP lookup through AD2
    }
}
