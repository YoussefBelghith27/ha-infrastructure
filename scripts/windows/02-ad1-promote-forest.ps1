<#
.SYNOPSIS
    Step 2 - Install AD DS / DNS / DHCP roles and create the stage.com forest.
.NOTES
    Run on: AD1, after 01-ad1-network.ps1.
    After the automatic reboot, log in as STAGE\Administrateur.
#>
. "$PSScriptRoot\00-config.ps1"

Install-WindowsFeature `
    -Name AD-Domain-Services, DNS, DHCP `
    -IncludeManagementTools `
    -IncludeAllSubFeature

Import-Module ADDSDeployment

# DSRM password (Directory Services Restore Mode) - asked at run time
$dsrm = Read-Secret "DSRM (Safe Mode) password"

Install-ADDSForest `
    -DomainName                    $DomainName `
    -DomainNetbiosName             $DomainNetbios `
    -ForestMode                    "WinThreshold" `
    -DomainMode                    "WinThreshold" `
    -InstallDns:$true `
    -DatabasePath                  $NtdsPath `
    -LogPath                       $NtdsPath `
    -SysvolPath                    $SysvolPath `
    -SafeModeAdministratorPassword $dsrm `
    -Force:$true
