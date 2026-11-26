# 3. Active Directory, DNS and DHCP

## Goal
One central place for identities, name resolution and IP addressing.

## Domain controller (PowerShell, as Administrator)
```powershell
# Static IP first: 10.0.10.10/24, gateway 10.0.10.1, DNS 127.0.0.1
Rename-Computer -NewName DC01 -Restart

Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
Install-ADDSForest -DomainName "lab.local" -DomainNetbiosName "LAB" -InstallDns
```
*In production, prefer a sub-domain of a domain you own (for example `ad.company.com`) instead of `.local`.*

## DHCP scopes
```powershell
Install-WindowsFeature DHCP -IncludeManagementTools
Add-DhcpServerInDC -DnsName "DC01.lab.local" -IPAddress 10.0.10.10

Add-DhcpServerv4Scope -Name "USERS" -StartRange 10.0.20.100 -EndRange 10.0.20.200 -SubnetMask 255.255.255.0
Set-DhcpServerv4OptionValue -ScopeId 10.0.20.0 -Router 10.0.20.1 -DnsServer 10.0.10.10 -DnsDomain "lab.local"
```

## Structure
- One OU per department, one security group per department (`GRP_<Department>`).
- Users are created in bulk with [`scripts/New-ADUsersFromCsv.ps1`](../scripts/New-ADUsersFromCsv.ps1):
```powershell
.\New-ADUsersFromCsv.ps1 -CsvPath ..\data\users.csv -BaseOU "OU=Lab,DC=lab,DC=local" -WhatIf   # dry run
.\New-ADUsersFromCsv.ps1 -CsvPath ..\data\users.csv -BaseOU "OU=Lab,DC=lab,DC=local"
```
- GPOs: password policy, drive mapping per department, wallpaper with the company rules.

## Checks
- The client joins the domain and gets its address from the DC through the pfSense relay.
- `gpresult /r` on the client shows the expected GPOs.
