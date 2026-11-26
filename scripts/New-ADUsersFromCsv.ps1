<#
.SYNOPSIS
    Creates Active Directory users in bulk from a CSV file.

.DESCRIPTION
    Reads a CSV file (FirstName, LastName, Department, Title), builds a unique
    login for each person, creates the account in the OU of their department
    (the OU is created if it does not exist yet), adds the user to the matching
    group and writes a report of what was done.

    Run it with -WhatIf first to see what would happen without changing anything.

.PARAMETER CsvPath
    Path to the CSV file. Separator: semicolon.

.PARAMETER BaseOU
    Distinguished name of the parent OU, for example "OU=Lab,DC=lab,DC=local".

.PARAMETER ReportPath
    Where to write the CSV report (logins and results).

.EXAMPLE
    .\New-ADUsersFromCsv.ps1 -CsvPath ..\data\users.csv -BaseOU "OU=Lab,DC=lab,DC=local" -WhatIf

.NOTES
    Author : Antoine Ricci — TSSR homelab
    Needs  : RSAT / ActiveDirectory module, rights to create users and OUs.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$CsvPath,
    [Parameter(Mandatory)][string]$BaseOU,
    [string]$ReportPath = ".\ad-users-report.csv"
)

Import-Module ActiveDirectory -ErrorAction Stop

$domain = (Get-ADDomain).DNSRoot

function Remove-Accents([string]$Text) {
    $normalized = $Text.Normalize([Text.NormalizationForm]::FormD)
    -join ($normalized.ToCharArray() | Where-Object {
        [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark'
    })
}

function New-Login([string]$First, [string]$Last) {
    # first letter of first name + last name, lower case, no accents or spaces: jdupont
    $base = (Remove-Accents ($First.Substring(0, 1) + $Last)).ToLower() -replace '[^a-z0-9]', ''
    $base = $base.Substring(0, [Math]::Min(18, $base.Length))
    $login = $base
    $i = 2
    while (Get-ADUser -Filter "SamAccountName -eq '$login'" -ErrorAction SilentlyContinue) {
        $login = "$base$i"
        $i++
    }
    return $login
}

function New-TempPassword {
    # 16 characters from an unambiguous set; the user must change it at first logon
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#$%*?'.ToCharArray()
    -join (1..16 | ForEach-Object { $chars | Get-Random })
}

$users  = Import-Csv -Path $CsvPath -Delimiter ';'
$report = foreach ($u in $users) {
    $ou    = "OU=$($u.Department),$BaseOU"
    $group = "GRP_$($u.Department)"
    $login = New-Login $u.FirstName $u.LastName
    $status = 'Created'

    try {
        if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$ou'" -ErrorAction SilentlyContinue)) {
            if ($PSCmdlet.ShouldProcess($ou, 'Create OU')) {
                New-ADOrganizationalUnit -Name $u.Department -Path $BaseOU -ProtectedFromAccidentalDeletion $true
            }
        }
        if (-not (Get-ADGroup -Filter "Name -eq '$group'" -ErrorAction SilentlyContinue)) {
            if ($PSCmdlet.ShouldProcess($group, 'Create group')) {
                New-ADGroup -Name $group -GroupScope Global -GroupCategory Security -Path $ou
            }
        }
        if ($PSCmdlet.ShouldProcess($login, 'Create user')) {
            New-ADUser -Name "$($u.FirstName) $($u.LastName)" `
                -GivenName $u.FirstName -Surname $u.LastName `
                -SamAccountName $login -UserPrincipalName "$login@$domain" `
                -Title $u.Title -Department $u.Department -Path $ou `
                -AccountPassword (ConvertTo-SecureString (New-TempPassword) -AsPlainText -Force) `
                -ChangePasswordAtLogon $true -Enabled $true
            Add-ADGroupMember -Identity $group -Members $login
        } else {
            $status = 'WhatIf'
        }
    } catch {
        $status = "Error: $($_.Exception.Message)"
    }

    [pscustomobject]@{
        Login      = $login
        Name       = "$($u.FirstName) $($u.LastName)"
        Department = $u.Department
        Group      = $group
        Status     = $status
    }
}

$report | Export-Csv -Path $ReportPath -Delimiter ';' -NoTypeInformation -Encoding UTF8
$report | Format-Table -AutoSize
Write-Host "Report written to $ReportPath. Passwords are temporary: share them through a secure channel, never in this report."
