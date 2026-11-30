<#
.SYNOPSIS
    Step 10 - Bulk-create domain users from users.csv.
.DESCRIPTION
    For each row: samAccountName = first letter of first name + last name,
    lower case, no spaces (Ahmed Ben Ali -> abenali). The account is created
    in OU=Utilisateurs of its department, added to its security group, and
    must change its password at first logon. Existing accounts are skipped.
.PARAMETER CsvPath
    Path to the CSV file (default: users.csv next to this script).
.NOTES
    Run on: AD1 as domain admin, after 09-ou-groups-structure.ps1.
#>
param(
    [string]$CsvPath = "$PSScriptRoot\users.csv"
)
. "$PSScriptRoot\00-config.ps1"
Import-Module ActiveDirectory

$initialPwd = Read-Secret "Initial password for new accounts (min 12 chars, complex)"
$users = Import-Csv $CsvPath -Encoding UTF8

foreach ($u in $users) {
    $sam = (($u.Prenom.Substring(0,1) + $u.Nom).ToLower()) -replace '\s', ''
    $ouPath = "OU=Utilisateurs,OU=$($u.Departement),$BaseOU"

    if (Get-ADUser -Filter "SamAccountName -eq '$sam'" -ErrorAction SilentlyContinue) {
        Write-Host "[=] $sam already exists, skipped" -ForegroundColor Yellow
        continue
    }

    New-ADUser `
        -GivenName             $u.Prenom `
        -Surname               $u.Nom `
        -Name                  "$($u.Prenom) $($u.Nom)" `
        -SamAccountName        $sam `
        -UserPrincipalName     "$sam@$DomainName" `
        -EmailAddress          $u.Email `
        -Department            $u.Departement `
        -Title                 $u.Titre `
        -Path                  $ouPath `
        -AccountPassword       $initialPwd `
        -Enabled               $true `
        -PasswordNeverExpires  $false `
        -ChangePasswordAtLogon $true

    Add-ADGroupMember -Identity $u.Groupe -Members $sam
    Write-Host "[+] $sam -> $($u.Departement)" -ForegroundColor Green
}

Get-ADUser -Filter * -Properties Department, Title |
    Where-Object { $_.Department } |
    Select-Object Name, SamAccountName, Department, Title |
    Sort-Object Department | Format-Table -AutoSize
