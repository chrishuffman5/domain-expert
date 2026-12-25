# Win32 Apps, Scripts, and Remediations

## Packaging tool

> Source: https://github.com/microsoft/Microsoft-Win32-Content-Prep-Tool/blob/master/README.md

Syntax: `IntuneWinAppUtil -c <setup_folder> -s <setup_file> -o <output_folder> [-a <catalog_folder>] [-q|-qq]`

| Switch | Effect |
|---|---|
| `-c` | Source folder. Every file in it goes into the package |
| `-s` | Setup file |
| `-o` | Output folder |
| `-a` | Catalog folder; all files are treated as catalog files (Windows 10 S mode) |
| `-q` | Quiet; overwrites output and creates the output folder |
| `-qq` | As `-q`, with no console output; wins if both are given |
| `-v` | Tool version (1.8.2 and later) |

- The tool requires .NET Framework 4.7.2. With no arguments it prompts, so always pass arguments in a pipeline.
- For an MSI setup file, the tool extracts the information Intune needs.
- The output includes the decryption information. Protect an `.intunewin` file like the original installer, and never put credentials in the source folder.

## App configuration limits

> Source: https://learn.microsoft.com/en-us/intune/app-management/deployment/add-win32

| Item | Value |
|---|---|
| Package size | 30 GB per app |
| Install time limit | Default 60 minutes, maximum 1440 |
| PowerShell script installer | 50 KB |
| Dependency graph | 100 apps, including the app itself |
| Supersedence graph | 10 apps |
| Retry return code | 3 attempts, 5 minutes apart |
| Required app not detected | Offered again within about 24 hours |

- Install behavior is System or User. Entra registered devices use System.
- Requirement rules cover architecture, minimum OS, disk, RAM, CPU, and file, registry, or script checks. Use requirements for "should this device get it", and detection for "is it there".
- Return code types are Success, Failed, Retry, Soft reboot, and Hard reboot. A hard reboot blocks the next Win32 app until restart. When restart behavior follows return codes, a hard reboot notifies the user of a restart in 120 minutes.
- Dependencies install automatically by default, accept only Win32 apps, and are not applied on uninstall.
- Example uninstall commands: `msiexec /x "{GUID}"` and `ApplicationName.exe /quiet`. Environment variables are not expanded there.

## Detection

> Source: https://learn.microsoft.com/en-us/intune/app-management/deployment/add-win32

| Rule | Notes |
|---|---|
| MSI | Product code, optional version check; one MSI rule per app |
| File | Path plus existence or a property |
| Registry | Key or value |
| Script | Detected only with exit 0 and STDOUT text; any STDERR output means not installed |

- All rules must pass.
- UTF-8 with BOM is recommended for the detection script. Its signature check is off by default.

> Source: https://learn.microsoft.com/en-us/intune/app-management/deployment/troubleshoot-win32

- For version checks in script rules, read the file with `[System.Diagnostics.FileVersionInfo]::GetVersionInfo("<path>").FileVersion`, write the value, and exit 0.
- Compare versions as `[version]` objects, not strings. String comparison puts 10.0 before 9.0.

## Platform PowerShell scripts

> Source: https://learn.microsoft.com/en-us/intune/device-management/tools/run-powershell-scripts-windows

- Size must be under 200 KB (ASCII). Execution times out after 30 minutes.
- "Logged on credentials" set to Yes means user context; No means SYSTEM. The signature check requires a trusted publisher. The 64-bit host option has no effect on 32-bit hardware.
- Defaults: logged-on credentials Yes (user context), signature check Yes, 64-bit host No (32-bit). Set all three explicitly.
- The IME looks for new or changed scripts after every reboot. A script runs once and again only when the script or policy changes.
- A failure is retried on the next three consecutive IME check-ins, about 8 hours apart. To retest sooner, change the script or policy.
- No user sign-in is required. A device-assigned script runs for every new user who signs in.
- Scripts need an Entra joined device. Registered-only, Surface Hub, and S mode devices do not get them.
- A badly wrong system clock makes scripts fail.
- The IME cleans up script logs after execution, so write your own non-sensitive log if you need history.

## Remediations

> Source: https://learn.microsoft.com/en-us/intune/device-management/tools/deploy-remediations

- Eligible devices are Entra joined or hybrid joined, and either MDM-enrolled Windows Enterprise, Pro, or Education, or co-managed.
- Per-user licensing is required: Windows Enterprise E3/E5, Education A3/A5, or VDA. An Intune Service Administrator must confirm this before first use.
- Limit: 200 script packages. A package can be detection only.
- Only detection exit code 1 starts remediation.
- Output is capped at 2,048 characters. Return a short status line, not a dump.
- Signature check on: the device execution policy applies, and the certificate must be in Trusted Publishers. Signature check off: the script runs with Bypass.
- Schedules are Once, Hourly (under 24-hour interval), and Daily. They use local time unless you select UTC. Missed runs execute when the device is back online.
- Clients fetch schedules at restart, at sign-in, and every 8 hours. A schedule change is not instant.
- Recurring results are reported when they change, otherwise every 7 days. A stale "last reported" date is not proof that the script stopped.

Detection half of a remediation:

```powershell
try {
    $svc = Get-Service -Name 'W32Time' -ErrorAction Stop
    if ($svc.StartType -eq 'Disabled') {
        Write-Output 'W32Time is disabled'
        exit 1          # start the remediation script
    }
    Write-Output 'OK'
    exit 0
}
catch {
    Write-Output "Check failed: $($_.Exception.Message)"
    exit 2              # reported, but remediation does not run
}
```

Using a third exit code separates "broken" from "could not check", so the fix never runs on bad evidence.

## Intune Management Extension

> Source: https://learn.microsoft.com/en-us/intune/device-management/tools/management-extension-windows

- Assigned payloads that install it include PowerShell scripts, remediations, custom compliance discovery scripts, Win32 apps, Endpoint analytics, Remote Help, Managed Installer, and BIOS configuration.
- It checks in every 8 hours and right after the Enrollment Status Page (ESP) or device preparation.
- It is removed when scripts are no longer assigned, the device is unmanaged, or the agent stays irrecoverable for 24 awake hours.
- On co-managed devices, Win32 apps need the Apps workload set to Pilot Intune or Intune. PowerShell scripts run even when that workload stays with Configuration Manager.

## Sources

- https://github.com/microsoft/Microsoft-Win32-Content-Prep-Tool/blob/master/README.md
- https://learn.microsoft.com/en-us/intune/app-management/deployment/add-win32
- https://learn.microsoft.com/en-us/intune/app-management/deployment/troubleshoot-win32
- https://learn.microsoft.com/en-us/intune/device-management/tools/run-powershell-scripts-windows
- https://learn.microsoft.com/en-us/intune/device-management/tools/deploy-remediations
- https://learn.microsoft.com/en-us/intune/device-management/tools/management-extension-windows

Fetched: 2026-12-24
