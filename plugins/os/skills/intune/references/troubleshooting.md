# Intune Troubleshooting on Windows

## IME logs

> Source: https://learn.microsoft.com/en-us/intune/device-management/tools/management-extension-windows

Folder: `C:\ProgramData\Microsoft\IntuneManagementExtension\Logs`. CMTrace reads the format.

| Log | Open it for |
|---|---|
| `IntuneManagementExtension.log` | Check-ins, policy retrieval, agent errors. Start here |
| `AppWorkload.log` | Win32 app processing |
| `AppActionProcessor.log` | Detection and applicability decisions |
| `AgentExecutor.log` | Platform script execution |
| `HealthScripts.log` | Remediations |
| `ClientCertCheck.log` | Client certificate checks |
| `ClientHealth.log` | Agent health |
| `Win32AppInventory.log` | App inventory |
| `DeviceHealthMonitoring.log`, `Sensor.log`, `NotificationInfra.log` | Health monitoring, sensors, notifications |

- "Never offered" and "offered but failed" are different problems. If `AppActionProcessor.log` shows not applicable or already detected, fix the rule, not the installer.
- To collect logs remotely, use the app's Installation details > Collect logs in the portal.

## IME missing or inactive

> Source: https://learn.microsoft.com/en-us/intune/device-management/tools/management-extension-windows

| Check | Detail |
|---|---|
| Anything assigned? | The agent installs only when a payload needs it |
| Join state | An Entra registered device is not enough for scripts; confirm with `dsregcmd /status` |
| Agent version | Older than 1.58.103.0 gets no payloads |
| Edition | S mode cannot install the agent |
| Network | Needs Intune endpoints and Windows Push Notification Services (WNS) |
| Proxy | A user-only proxy leaves SYSTEM without a path until a user signs in; `bitsadmin /util /setieproxy` can set one |
| Agent config | `Microsoft.Management.Services.IntuneWindowsAgent.exe.config` was edited |

- If user-targeted payloads stop across the tenant, check whether the "Microsoft Intune Windows Agent" enterprise app has been disabled. If it keeps being disabled, Microsoft's fix is to delete that service principal through Graph. This is tenant-wide: get owner approval first.

## Win32 environment checks

> Source: https://learn.microsoft.com/en-us/intune/app-management/deployment/troubleshoot-win32

- Antivirus can block content extraction. On x64, Microsoft lists `C:\Program Files (x86)\Microsoft Intune Management Extension\Content` and `C:\windows\IMECache` as exclusions. Confirm that antivirus is the cause before adding them, because they reduce scanning.
- Win32 apps are supported on x86, x64, and ARM64. Windows in S mode is not supported.

## MDM diagnostic report

> Source: https://learn.microsoft.com/en-us/windows/client-management/mdm-collect-logs

- UI: Settings > Accounts > Access work or school > the account > Info > Create report. Output goes to `C:\Users\Public\Documents\MDMDiagnostics`.
- Command line:

```powershell
$out = 'C:\Users\Public\Documents\MDMDiagReport.zip'
mdmdiagnosticstool.exe -area 'DeviceEnrollment;DeviceProvisioning;Autopilot' -zip $out
```

- The ZIP holds `MDMDiagHtmlReport.html` (policy summary), `MDMDiagReport.xml`, registry data, event logs, and Autopilot traces.
- Open the HTML report first to see whether the policy reached the device. If it did not, the problem is assignment, filter, or check-in, not the setting.
- The Public folder is readable by other local users. Move the ZIP after collection.

## MDM event log

> Source: https://learn.microsoft.com/en-us/windows/client-management/mdm-collect-logs

Event Viewer: Applications and Services Logs > Microsoft > Windows > DeviceManagement-Enterprise-Diagnostic-Provider > Admin. To see the Debug log, turn on View > Show Analytic and Debug Logs.

```powershell
#Requires -Version 7.0
# The wildcard avoids depending on the exact channel spelling
Get-WinEvent -ListLog '*DeviceManagement-Enterprise-Diagnostic*' |
    Where-Object LogName -like '*/Admin' |
    ForEach-Object {
        Get-WinEvent -FilterHashtable @{
            LogName = $_.LogName
            StartTime = (Get-Date).AddDays(-2)
        } -ErrorAction SilentlyContinue
    } |
    Select-Object TimeCreated, Id, LevelDisplayName, Message -First 50
```

## Automatic enrollment failures

> Source: https://learn.microsoft.com/en-us/windows/client-management/mdm-diagnose-enrollment

| Evidence | Meaning |
|---|---|
| Event 75 in the MDM Admin log | Automatic enrollment succeeded |
| Event 76 | Automatic enrollment failed; use its error code |
| Neither event | Enrollment probably never triggered; check Task Scheduler |
| Task Scheduler event 107 | The enrollment task was triggered |
| Task Scheduler event 102 | The task finished, whether or not enrollment worked |
| Task Scheduler event 7016 with 2149056522 | Can mean stale entries under `HKLM\Software\Microsoft\Enrollments` |

- Check `dsregcmd /status` first. Without `AzureAdPrt : YES` for the signed-in user, fix sign-in before enrollment.
- Export `HKLM\Software\Microsoft\Enrollments` before removing anything, and confirm the entry belongs to an old management tool.
- A device still enrolled in another MDM must unenroll first.

## Sources

- https://learn.microsoft.com/en-us/intune/device-management/tools/management-extension-windows
- https://learn.microsoft.com/en-us/intune/app-management/deployment/troubleshoot-win32
- https://learn.microsoft.com/en-us/windows/client-management/mdm-collect-logs
- https://learn.microsoft.com/en-us/windows/client-management/mdm-diagnose-enrollment
- https://learn.microsoft.com/en-us/intune/device-enrollment/windows/guide

Fetched: 2026-12-24
