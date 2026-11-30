<#
.SYNOPSIS
    Step 4 - Promote AD2 as an additional domain controller (replica of AD1).
.NOTES
    Run on: AD2, once it is a member of stage.com.
    Full AD replication from AD1 starts automatically.
#>
. "$PSScriptRoot\00-config.ps1"

Install-WindowsFeature `
    -Name AD-Domain-Services, DNS, DHCP `
    -IncludeManagementTools

Import-Module ADDSDeployment

$cred = Get-Credential -Message "Domain admin (STAGE\Administrateur)"
$dsrm = Read-Secret "DSRM (Safe Mode) password for AD2"

Install-ADDSDomainController `
    -DomainName                    $DomainName `
    -InstallDns:$true `
    -Credential                    $cred `
    -DatabasePath                  $NtdsPath `
    -LogPath                       $NtdsPath `
    -SysvolPath                    $SysvolPath `
    -SafeModeAdministratorPassword $dsrm `
    -Force:$true
