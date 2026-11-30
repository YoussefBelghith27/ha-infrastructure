<#
.SYNOPSIS
    Step 11 - Create and link the 6 GPOs (security + per-department policies).
.DESCRIPTION
    | GPO                  | Linked to          | Main settings                          |
    |----------------------|--------------------|----------------------------------------|
    | GPO_Securite_Globale | stage.com (root)   | Password policy, lockout, audit log    |
    | GPO_Direction        | OU=Direction       | Wallpaper, secure screensaver 10 min   |
    | GPO_Informatique     | OU=Informatique    | regedit / cmd / RDP allowed            |
    | GPO_RH               | OU=RH              | USB storage blocked, forced wallpaper  |
    | GPO_Commercial       | OU=Commercial      | No Control Panel, no cmd               |
    | GPO_Fond_Ecran       | STAGE_ENTREPRISE   | Common wallpaper, NTP -> AD1           |
.NOTES
    Run on: AD1 as domain admin. Wallpapers are expected in C:\Wallpapers\
    on the clients (or replace with a \\stage.com\NETLOGON\ path).
#>
. "$PSScriptRoot\00-config.ps1"
Import-Module GroupPolicy, ActiveDirectory

function New-LinkedGPO($Name, $Comment, $Target) {
    if (-not (Get-GPO -Name $Name -ErrorAction SilentlyContinue)) {
        New-GPO -Name $Name -Comment $Comment | Out-Null
    }
    New-GPLink -Name $Name -Target $Target -ErrorAction SilentlyContinue | Out-Null
    Write-Host "[+] $Name -> $Target" -ForegroundColor Green
}

$ouDir = "OU=Direction,$BaseOU"
$ouIT  = "OU=Informatique,$BaseOU"
$ouRH  = "OU=RH,$BaseOU"
$ouCom = "OU=Commercial,$BaseOU"

# ---------------- 1. Global security (domain root) ----------------------
New-LinkedGPO "GPO_Securite_Globale" "Securite globale domaine" $DomainDN

# Domain password policy: 12 chars, complexity, history 10, 90 days
Set-ADDefaultDomainPasswordPolicy -Identity $DomainName `
    -MinPasswordLength 12 -PasswordHistoryCount 10 `
    -MaxPasswordAge 90.00:00:00 -MinPasswordAge 1.00:00:00 `
    -ComplexityEnabled $true -ReversibleEncryptionEnabled $false

# Lockout: 5 failed attempts -> locked 30 min (anti brute-force)
Set-ADDefaultDomainPasswordPolicy -Identity $DomainName `
    -LockoutThreshold 5 -LockoutDuration 00:30:00 -LockoutObservationWindow 00:30:00

# Security event log: 100 MB
Set-GPRegistryValue -Name "GPO_Securite_Globale" `
    -Key "HKLM\Software\Policies\Microsoft\Windows\EventLog\Security" `
    -ValueName "MaxSize" -Type DWord -Value 102400

# ---------------- 2. Direction ------------------------------------------
New-LinkedGPO "GPO_Direction" "Acces complet Direction" $ouDir
$desk = "HKCU\Control Panel\Desktop"
Set-GPRegistryValue -Name "GPO_Direction" -Key $desk -ValueName "Wallpaper"           -Type String -Value "C:\Wallpapers\direction.jpg"
Set-GPRegistryValue -Name "GPO_Direction" -Key $desk -ValueName "ScreenSaveTimeOut"   -Type String -Value "600"
Set-GPRegistryValue -Name "GPO_Direction" -Key $desk -ValueName "ScreenSaverIsSecure" -Type String -Value "1"

# ---------------- 3. Informatique ---------------------------------------
New-LinkedGPO "GPO_Informatique" "Outils admin IT" $ouIT
Set-GPRegistryValue -Name "GPO_Informatique" `
    -Key "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\System" `
    -ValueName "DisableRegistryTools" -Type DWord -Value 0
Set-GPRegistryValue -Name "GPO_Informatique" `
    -Key "HKCU\Software\Policies\Microsoft\Windows\System" `
    -ValueName "DisableCMD" -Type DWord -Value 0
Set-GPRegistryValue -Name "GPO_Informatique" `
    -Key "HKLM\System\CurrentControlSet\Control\Terminal Server" `
    -ValueName "fDenyTSConnections" -Type DWord -Value 0

# ---------------- 4. RH -------------------------------------------------
New-LinkedGPO "GPO_RH" "Securite RH" $ouRH
# Block all removable storage (data exfiltration)
Set-GPRegistryValue -Name "GPO_RH" `
    -Key "HKLM\Software\Policies\Microsoft\Windows\RemovableStorageDevices" `
    -ValueName "Deny_All" -Type DWord -Value 1
Set-GPRegistryValue -Name "GPO_RH" `
    -Key "HKLM\Software\Policies\Microsoft\Windows\RemovableStorageDevices\{53f5630d-b6bf-11d0-94f2-00a0c91efb8b}" `
    -ValueName "Deny_Write" -Type DWord -Value 1
# Forced wallpaper (user cannot change it)
$polSys = "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\System"
Set-GPRegistryValue -Name "GPO_RH" -Key $polSys -ValueName "Wallpaper"      -Type String -Value "C:\Wallpapers\rh.jpg"
Set-GPRegistryValue -Name "GPO_RH" -Key $polSys -ValueName "WallpaperStyle" -Type String -Value "2"

# ---------------- 5. Commercial -----------------------------------------
New-LinkedGPO "GPO_Commercial" "Restrictions Commercial" $ouCom
Set-GPRegistryValue -Name "GPO_Commercial" `
    -Key "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" `
    -ValueName "NoControlPanel" -Type DWord -Value 1
# DisableCMD: 1 = cmd AND .bat scripts blocked, 2 = only the interactive prompt
Set-GPRegistryValue -Name "GPO_Commercial" `
    -Key "HKCU\Software\Policies\Microsoft\Windows\System" `
    -ValueName "DisableCMD" -Type DWord -Value 1

# ---------------- 6. Common wallpaper + NTP -----------------------------
New-LinkedGPO "GPO_Fond_Ecran" "Fond commun + NTP" $BaseOU
Set-GPRegistryValue -Name "GPO_Fond_Ecran" -Key $desk -ValueName "Wallpaper" -Type String -Value "C:\Wallpapers\entreprise.jpg"
# Time source = AD1 (Kerberos breaks if clocks drift > 5 min)
$w32 = "HKLM\System\CurrentControlSet\Services\W32Time\Parameters"
Set-GPRegistryValue -Name "GPO_Fond_Ecran" -Key $w32 -ValueName "NtpServer" -Type String -Value "$AD1_IP,0x1"
Set-GPRegistryValue -Name "GPO_Fond_Ecran" -Key $w32 -ValueName "Type"      -Type String -Value "NTP"

# ---------------- Push to clients + checks ------------------------------
foreach ($pc in "PC-DIR-01", "PC-IT-01", "PC-RH-01", "PC-COM-01") {
    Invoke-GPUpdate -Computer $pc -Force -ErrorAction SilentlyContinue
}

Get-GPO -All | Select-Object DisplayName, GpoStatus, CreationTime
Get-GPInheritance -Target $BaseOU
