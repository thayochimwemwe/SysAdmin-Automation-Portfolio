<#
.SYNOPSIS
    Automates Active Directory user creation from an HR CSV file.
.DESCRIPTION
    Reads new hire data, checks for duplicate usernames, creates AD accounts,
    assigns security groups, and logs all actions. Supports -WhatIf.
.EXAMPLE
    .\Invoke-UserOnboarding.ps1 -CsvPath ".\new_hires.csv" -Domain "corp.local" -WhatIf
#>

[CmdletBinding(SupportsShouldProcess)]
param (
    [Parameter(Mandatory = $true)]
    [ValidateScript({ Test-Path $_ })]
    [string]$CsvPath,

    [Parameter(Mandatory = $true)]
    [string]$Domain,

    [Parameter(Mandatory = $false)]
    [string]$LogPath = ".\Onboarding_Log_$(Get-Date -Format 'yyyyMMdd_HHmmss').csv"
)

# Import the Active Directory module
Import-Module ActiveDirectory -ErrorAction Stop

# Prompt securely for a default temporary password (never hardcode passwords!)
$DefaultPassword = Read-Host -Prompt "Enter temporary password for new users" -AsSecureString

# Array to store audit results
$AuditLog = @()

# Read the CSV file
$Users = Import-Csv -Path $CsvPath

foreach ($User in $Users) {
    # 1. Generate standardized SamAccountName (e.g., tbanda)
    $BaseUsername = ($User.FirstName.Substring(0,1) + $User.LastName).ToLower() -replace '[^a-z0-9]', ''
    $SamAccountName = $BaseUsername
    $Counter = 1

    # 2. Collision Check: Append a number if the username already exists in AD
    while (Get-ADUser -Filter "SamAccountName -eq '$SamAccountName'" -ErrorAction SilentlyContinue) {
        $SamAccountName = "$BaseUsername$Counter"
        $Counter++
    }

    $UserPrincipalName = "$SamAccountName@$Domain"

    # 3. Use Splatting for clean, readable parameter passing
    $NewUserParams = @{
        Name                  = "$($User.FirstName) $($User.LastName)"
        GivenName             = $User.FirstName
        Surname               = $User.LastName
        SamAccountName        = $SamAccountName
        UserPrincipalName     = $UserPrincipalName
        Department            = $User.Department
        Title                 = $User.JobTitle
        Path                  = $User.OU
        AccountPassword       = $DefaultPassword
        Enabled               = $true
        ChangePasswordAtLogon = $true
        ErrorAction           = 'Stop'
    }

    try {
        # Respect -WhatIf and -Confirm flags automatically
        if ($PSCmdlet.ShouldProcess($UserPrincipalName, "Create AD User and assign to $($User.SecurityGroup)")) {
            
            # Create the Active Directory user
            New-ADUser @NewUserParams
            Write-Host "[SUCCESS] Created user: $UserPrincipalName" -ForegroundColor Green

            # Assign to Department Security Group if specified
            if (-not [string]::IsNullOrWhiteSpace($User.SecurityGroup)) {
                Add-ADGroupMember -Identity $User.SecurityGroup -Members $SamAccountName -ErrorAction Stop
                Write-Host "   -> Added to group: $($User.SecurityGroup)" -ForegroundColor Cyan
            }

            $Status = "Success"
            $Notes  = "Account created and added to $($User.SecurityGroup)"
        }
        else {
            $Status = "WhatIf"
            $Notes  = "Simulation mode - no changes made"
        }
    }
    catch {
        Write-Warning "[ERROR] Failed to process $($User.FirstName) $($User.LastName): $($_.Exception.Message)"
        $Status = "Failed"
        $Notes  = $_.Exception.Message
    }

    # 4. Record structured log entry
    $AuditLog += [PSCustomObject]@{
        Timestamp      = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
        FullName       = "$($User.FirstName) $($User.LastName)"
        SamAccountName = $SamAccountName
        Department     = $User.Department
        Status         = $Status
        Notes          = $Notes
    }
}

# Export the final audit log to CSV
$AuditLog | Export-Csv -Path $LogPath -NoTypeInformation
Write-Host "`nProcess complete. Audit log saved to: $LogPath" -ForegroundColor Yellow
