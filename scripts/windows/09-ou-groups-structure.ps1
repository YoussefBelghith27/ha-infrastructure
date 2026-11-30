<#
.SYNOPSIS
    Step 9 - Create the OU tree and the department security groups.
.DESCRIPTION
    stage.com
     └─ STAGE_ENTREPRISE
         ├─ Direction     (Utilisateurs, Ordinateurs)
         ├─ Informatique  (Utilisateurs, Ordinateurs, Serveurs)
         ├─ RH            (Utilisateurs, Ordinateurs)
         ├─ Commercial    (Utilisateurs, Ordinateurs)
         └─ Groupes       (GRP_Direction, GRP_Informatique, GRP_RH, GRP_Commercial)
    Idempotent: each object is checked before creation, safe to re-run.
.NOTES
    Run on: AD1 as domain admin.
#>
. "$PSScriptRoot\00-config.ps1"
Import-Module ActiveDirectory

function New-OUIfNotExists($Name, $Path, $Desc) {
    $ouDN = "OU=$Name,$Path"
    if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$ouDN'" -ErrorAction SilentlyContinue)) {
        New-ADOrganizationalUnit -Name $Name -Path $Path -Description $Desc
        Write-Host "[+] OU $ouDN" -ForegroundColor Green
    }
}

function New-GroupIfNotExists($Name, $Path, $Desc) {
    if (-not (Get-ADGroup -Filter "Name -eq '$Name'" -ErrorAction SilentlyContinue)) {
        New-ADGroup -Name $Name -GroupScope Global -GroupCategory Security -Path $Path -Description $Desc
        Write-Host "[+] Group $Name" -ForegroundColor Green
    }
}

# Root OU
New-OUIfNotExists "STAGE_ENTREPRISE" $DomainDN "Racine entreprise"

# Department OUs + sub-OUs
foreach ($d in $Departments) {
    New-OUIfNotExists $d.Name $BaseOU "Departement $($d.Name)"
    $deptDN = "OU=$($d.Name),$BaseOU"
    New-OUIfNotExists "Utilisateurs" $deptDN "Comptes $($d.Name)"
    New-OUIfNotExists "Ordinateurs"  $deptDN "Postes $($d.Name)"
    if ($d.Name -eq "Informatique") {
        New-OUIfNotExists "Serveurs" $deptDN "Serveurs membres"
    }
}

# Groups OU + global security groups
New-OUIfNotExists "Groupes" $BaseOU "Groupes de securite"
$groupsDN = "OU=Groupes,$BaseOU"
foreach ($d in $Departments) {
    New-GroupIfNotExists $d.Group $groupsDN "Membres du departement $($d.Name)"
}

# Checks
Get-ADOrganizationalUnit -Filter * | Select-Object Name, DistinguishedName | Sort-Object DistinguishedName
Get-ADGroup -Filter * -SearchBase $groupsDN | Select-Object Name, GroupScope, GroupCategory
