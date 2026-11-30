<#
.SYNOPSIS
    Step 5 - Check AD1 <-> AD2 replication and FSMO roles.
.NOTES
    Run on: AD1 or AD2. Expected: 0 failures, all FSMO roles on AD1.
    Uncomment the /syncall line to force replication if they drift apart.
#>

Write-Host "`n=== FSMO roles ===" -ForegroundColor Cyan
netdom query fsmo

Write-Host "`n=== Domain controllers ===" -ForegroundColor Cyan
Get-ADDomainController -Filter * | Select-Object Name, IPv4Address, IsGlobalCatalog

Write-Host "`n=== Replication ===" -ForegroundColor Cyan
repadmin /showrepl
repadmin /replsummary
# repadmin /syncall /AdeP

Write-Host "`n=== Diagnostics ===" -ForegroundColor Cyan
dcdiag /test:replications /v
dcdiag /test:dns /v
