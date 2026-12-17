# Automated Active Directory User Onboarding (`Invoke-UserOnboarding.ps1`)

## Overview & Business Problem
Manual user provisioning in Active Directory (AD) is repetitive, time-consuming for Help Desk staff, and prone to human error (such as typos in usernames, missing security groups, or accounts placed in the wrong Organizational Unit). 

This PowerShell automation tool ingests a standardized HR CSV file, validates input data, provisions Active Directory accounts with dynamic username collision handling, assigns role-based security groups, and exports a structured CSV audit log for compliance.

---

## Key Features & Engineering Design
* **Safe Simulation Mode (`-WhatIf` / `-Confirm`):** Built with `[CmdletBinding(SupportsShouldProcess)]`, allowing administrators to dry-run HR imports and preview changes before touching production Active Directory objects.
* **Automatic Username Collision Handling:** Generates standardized `SamAccountName` formats (`FirstInitial + LastName`) and automatically queries AD to append incremental numbers (`jdoe1`, `jdoe2`) if an account already exists.
* **Zero Hardcoded Credentials:** Prompts securely at runtime using `Read-Host -AsSecureString` and enforces password resets upon first login (`-ChangePasswordAtLogon $true`).
* **Fault-Tolerant Error Handling:** Uses `Try / Catch` blocks with `-ErrorAction Stop` so a single malformed row in a CSV file logs an error without crashing the rest of the batch job.
* **Structured Audit Logging:** Exports a timestamped CSV report detailing the outcome (`Success`, `Failed`, or `WhatIf`) for every processed user.

---

## Prerequisites
* Windows Server 2019/2022/2025 or Windows 10/11 with **RSAT: Active Directory Domain Services Tools** installed.
* PowerShell 5.1 or PowerShell 7+.
* Active Directory permissions to create user objects and modify group memberships in the target OUs.

---

## Input CSV Format
The script expects a CSV file with the following headers (`new_hires.csv`):

```csv
FirstName,LastName,Department,JobTitle,OU,SecurityGroup
Tendai,Banda,IT,Junior SysAdmin,"OU=IT,OU=Departments,DC=chimzy,DC=com",GRP_IT_Staff
Chisomo,Phiri,Finance,Accountant,"OU=Finance,OU=Departments,DC=chimzy,DC=com",GRP_Finance_Users
```

---

## Usage Examples

### 1. Dry Run (Recommended First Step)
Preview all changes without modifying Active Directory:
```powershell
.\Invoke-UserOnboarding.ps1 -CsvPath ".\sample_new_hires.csv" -Domain "corp.local" -WhatIf
```

### 2. Live Execution
Provision accounts and generate a custom audit log:
```powershell
.\Invoke-UserOnboarding.ps1 -CsvPath ".\new_hires.csv" -Domain "chimzy.com" -LogPath ".\Onboarding_Log.csv"
```

---

## Proof of Execution (Lab Results)

### PowerShell Execution & Audit Output
> `![PowerShell Execution](screenshots/Powershell-output.png)`

### Active Directory Verification
> *[Tip: Drag and drop a screenshot of Active Directory Users and Computers (ADUC) showing the newly created accounts here]*
> `![ADUC Verification](screenshots/User-Chisomo-Phiri.png)`
> `![ADUC Verification](screenshots/User-Tendai Banda.png)`
> `![ADUC Verification](screenshots/User-Thabo Mwale.png)`



