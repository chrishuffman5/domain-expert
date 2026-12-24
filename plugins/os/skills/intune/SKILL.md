---
name: intune
description: "Microsoft Intune endpoint management: enrollment, Windows Autopilot vs device preparation, settings catalog and baselines, compliance, assignment filters, Win32 app packaging and detection, IME, platform scripts, remediations, app protection (MAM), update rings, EPM, Cloud PKI, RBAC, Multi Admin Approval, Graph PowerShell automation. WHEN: \"Intune\", \"intunewin\", \"IntuneWinAppUtil\", \"detection rule\", \"IntuneManagementExtension.log\", \"AppWorkload.log\", \"Company Portal\", \"Autopilot\", \"ESP\", \"device not compliant\", \"assignment filter\", \"remediation script\", \"mdmdiagnosticstool\", \"update ring\". Do NOT use for Windows OS internals (windows-client), Apple MDM protocol or other MDMs (macos-mdm-deployment), Platform SSO (macos-platform-sso), Conditional Access policy design (entra-id), Defender tuning (defender-endpoint), M365 services (m365), or general PowerShell (powershell)."
license: MIT
---

# Microsoft Intune

Intune is a cloud service whose results appear only after a device checks in, evaluates, and reports. Start a diagnosis by checking your assumptions about which agent does the work, when it runs, in which context, and what counts as success. This skill covers those points for the Intune side only.

## Routing

| Request | Load |
|---|---|
| Win32 packaging, detection, return codes, dependencies, platform scripts, remediations | `references/apps-scripts-remediations.md` |
| "It didn't install / apply / enroll", which log, MDM diagnostics, event IDs | `references/troubleshooting.md` |
| Enrollment method, Autopilot vs device preparation, co-management | `references/enrollment-autopilot.md` |
| Compliance, noncompliance actions, conflicts, baselines, filters, update rings, app protection levels | `references/policy-compliance-updates.md` |
| RBAC, scope tags, Multi Admin Approval, EPM, reporting, licensing, Graph PowerShell | `references/admin-automation.md` |
| BitLocker, Cloud PKI, TLS, proxy inspection, PQC | `references/encryption.md` |
| What changed in service releases 2609 to 2611 | `references/versions/2611.md` |

## First question: which channel delivers it?

Windows devices have two independent delivery paths. Identify the path before you read a log or force a sync.

| Payload | Delivered by | Look in |
|---|---|---|
| Configuration, compliance settings, enrollment | MDM client built into Windows | DeviceManagement-Enterprise-Diagnostic-Provider event log, MDM diagnostic report |
| Win32 apps | Intune Management Extension (IME) | `AppWorkload.log`, `AppActionProcessor.log` |
| Platform PowerShell scripts | IME | `AgentExecutor.log` |
| Remediations | IME | `HealthScripts.log` |

- Never treat an MDM sync as proof that apps or scripts were re-evaluated. The IME checks in every 8 hours on its own schedule, independent of MDM sync.
- To force an IME check-in, use Company Portal > Settings > Sync, or restart the `IntuneManagementExtension` service.
- The IME installs itself only when something that needs it is assigned. No IME on a device with nothing assigned is normal, not a fault.
- IME agents older than 1.58.103.0 receive no Win32 apps, scripts, or remediations. Check the version early.

## Assignments and filters

- Pick groups for who, filters for which devices. A filter narrows an existing group assignment; it does not assign anything by itself.
- **Include filtered devices** keeps only matching devices. **Exclude filtered devices** drops matching ones. Selecting the wrong mode inverts the rollout, so read the mode back before you save.
- Filters are evaluated at enrollment and at each check-in, without waiting for group-membership processing. Prefer them over dynamic groups for device-property targeting when latency matters. The device still has to check in.
- Match the filter type to the payload. Managed-device filters cover Android, iOS/iPadOS, macOS, and Windows. Managed-app filters cover Android, iOS/iPadOS, and Windows, and work only with app protection and app configuration policies.
- Limits: 200 filters per tenant, 3,072 characters per rule.
- Test a rule on a pilot group first. Example rule: `(device.osVersion -eq "10.0.18362") and (device.manufacturer -eq "Microsoft")`.
- Do not assume every policy type accepts filters or every property exists on every platform. Check the assignment page for that workload.
- Duplicating a settings catalog policy copies settings and scope tags but not assignments. A duplicate that "does nothing" is usually unassigned.
- A delegated admin can use an exclude group only if it is nested in, or listed as, a scope group of their role assignment.

## Win32 app detection rules

Detection decides everything: whether to install, whether the install succeeded, and whether to install again.

- All configured rules must pass. Adding a rule makes detection stricter, never more forgiving.
- Always prove detection on two machines: one with the app (detected) and one without (not detected).
- An app that installs but is not detected reports failure, and a required app is offered again within about 24 hours. Repeated installs mean a detection problem until proven otherwise.
- Only one MSI rule is allowed per app. Pin the MSI version only if you want in-place self-updates to break detection.
- Prefer MSI, file, or registry rules. Use a script only when they cannot express the state.

### Exit codes mean opposite things in different features

| Script type | "Good" signal | "Act" signal |
|---|---|---|
| Win32 custom detection | Exit 0 **and** text on STDOUT = installed | Anything else = not installed |
| Remediation detection | Any exit other than 1 = no remediation | Exit 1 = run the remediation script |

- Exit 0 with no STDOUT is **not detected** for a Win32 app.
- Any STDERR output also makes a Win32 app not detected, even with exit 0. Catch errors and do not let them leak.
- Never reuse a remediation detection script as a Win32 detection script without rewriting its output.

Win32 detection script (device side, so keep it compatible with `powershell.exe`):

```powershell
$path = 'C:\Program Files\Contoso\App\app.exe'
$minimum = [version]'4.2.0.0'
try {
    if (-not (Test-Path -LiteralPath $path)) { exit 1 }
    $info = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($path)
    $found = [version]::new($info.FileMajorPart, $info.FileMinorPart,
                            $info.FileBuildPart, $info.FilePrivatePart)
    if ($found -ge $minimum) {
        Write-Output "Detected $found"   # STDOUT is required
        exit 0
    }
    exit 1
}
catch { exit 1 }                         # nothing goes to STDERR
```

- Save Win32 detection scripts as UTF-8 with BOM. Save remediation scripts as UTF-8, and **without** a BOM if signature checking is enforced.

## Win32 packaging and install

- Put only this app's files in the `-c` source folder. The tool compresses everything in it.

```powershell
.\IntuneWinAppUtil.exe -c C:\pkg\contoso\src -s setup.msi -o C:\pkg\contoso\out -q
```

- `-q` overwrites existing output. Keep the source folder, not the `.intunewin`, as the thing you version.
- Always test the silent install command as SYSTEM, in the same bitness, before upload. A user-context install that needs admin rights fails for standard users.
- The uninstall command does not expand environment variables. Use a full path or a wrapper script.
- The install time limit defaults to 60 minutes (maximum 1440). Raise it for large suites instead of letting them report failure.
- Map every return code the installer can emit. A hard-reboot code blocks the next Win32 app until the device restarts. Retry means three attempts, five minutes apart.
- Dependencies are Win32-only and are not applied on uninstall. Removing the parent app leaves them behind.
- During Autopilot enrollment, do not mix Win32 and line-of-business (LOB) apps: installs might fail. Device preparation supports the mix.

## Script context, bitness, and limits

Always set context, signature check and 64-bit host explicitly on every script. The defaults are user context, signature check on, and the 32-bit host, which is rarely what an admin script needs.

| | Platform script | Remediation | Win32 PowerShell script installer |
|---|---|---|---|
| Use for | One-time setup | Recurring check and fix | App install logic |
| Repeats | Runs once; again only if script or policy changes | Once, hourly, or daily | Driven by detection |
| Size or count limit | Under 200 KB | 200 script packages per tenant | 50 KB |
| Time limit | 30 minutes | See vendor page | App install limit |
| On failure | Retried on the next three IME check-ins | Next schedule | Return-code rules |

- Never use a platform script to enforce ongoing state. It will not rerun when a user undoes the change. Use a remediation or a policy.
- The IME host is 32-bit unless told otherwise, so a script can pass in your 64-bit console and fail on devices. From a Win32 command line, call `%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe` for 64-bit.
- Treat switching an existing script policy to the 64-bit host as a new deployment: pilot it and confirm the effect on the device, not just the reported status.
- A user-context script runs elevated for a user who is an administrator. Do not test only as a local admin.
- A device-assigned platform script runs for every new user who signs in. Make it idempotent.
- Scripts start before Win32 apps at startup, but are not guaranteed to finish first. Never make an app depend on a platform script; use a Win32 dependency.
- Registered-only (workplace-joined) devices do not get platform scripts. S mode devices get no IME at all.
- Do not put secrets or personal data in scripts or output. Do not reboot from a remediation script.
- Write device payloads for Windows PowerShell. Use PowerShell 7 for admin-side automation, not as an assumed runtime on endpoints.

## Compliance and Conditional Access timing

Compliance is a stored state that Conditional Access reads. Changing the device does not change access until the device evaluates, reports, and the state updates.

| Setting | Default | Why it matters |
|---|---|---|
| Devices with no compliance policy assigned | **Compliant** | An untargeted device passes a "require compliant device" grant. Change to Not compliant when compliance gates access |
| Compliance status validity period | 30 days (range 1-120) | No report inside the window makes the device noncompliant |
| Mark device noncompliant action | Day 0 | No grace: a failed setting becomes noncompliant immediately after evaluation |

- Before you switch unassigned devices to Not compliant, confirm every intended device has a policy. Otherwise you lock out new and forgotten devices together.
- Use the schedule on Mark device noncompliant for grace. Values run 0-365 days in 0.25-day steps (0.25 = 6 hours). Email alone gives warning, not grace.
- Order of work: assign compliance policies, let devices report, check results, have the identity team build the Conditional Access policy for the same user groups, test with What If, then enforce.
- For "I fixed it but still can't sign in", force a sync and check the compliance state in Intune before touching Conditional Access.
- Noncompliance does not retire anything. The action only adds the device to a list that an admin must act on.
- Remote lock as a noncompliance action does not cover Windows.
- Device-only licenses get no Conditional Access, app protection policies, or user-based features.
- Conditional Access policy design itself belongs to `security:entra-id`.

## Policy conflicts

- Compliance beats configuration for the same setting. Among compliance policies, the most restrictive wins.
- Configuration against configuration is **not** auto-resolved. The setting may not apply at all and is flagged as conflicted. There is no "last writer" or priority order to rely on.
- Give each setting one owner: endpoint security policy or baseline, not both. Baselines can also conflict with each other.
- Removing a setting from a catalog policy stops managing it. It does not restore the earlier value. Set the desired value explicitly, let it apply, then remove it.
- Likewise, deleting an update ring does not revert its settings on devices.
- Baselines never upgrade themselves. Old-version profiles become read-only for settings; use the change-version action, then review the differences.

## Autopilot or device preparation

Choose on required features, not on novelty. A device can use only one of the two.

| Need | Choose |
|---|---|
| Hybrid join, pre-provisioning, self-deploying, existing devices, Autopilot Reset | Autopilot |
| Co-management, DFCI, HoloLens, Teams Rooms, Windows 10 | Autopilot |
| Block the desktop until user configuration applies | Autopilot |
| No device registration step, Entra join only, user-driven or automatic | Device preparation |
| Win32 and LOB apps mixed during setup | Device preparation |

- Device preparation needs Windows 11 24H2 or later, or 23H2/22H2 with KB5035942 or later.
- Keep the setup-time app list to true essentials in either solution. Microsoft's page gives inconsistent device-preparation app limits, so check the live limit before you design to it.
- Autopilot needs Entra ID P1 or P2 and is for organization-owned devices only. Confirm device preparation prerequisites on the vendor page.

## Updates

- Rings set deferral, deadline, and restart behavior. A feature update policy holds a version. A quality update policy controls hotpatch and expedite. Do not try to pin a version with a ring deferral.
- Hotpatch is on by default for eligible devices. Opt out through a quality update policy, not through a ring.
- Feature, quality, and driver policies need a license with Autopatch entitlement and an Entra joined or hybrid joined device. Registered-only devices get rings only.
- Feature updates are not offered if the Microsoft Account Sign-In Assistant service is disabled or diagnostic data is below Required. Hardening images often break both.
- Do not assign custom rings to Autopatch-managed devices; Autopatch may maintain its own.

## Automation with Microsoft Graph PowerShell

Run admin automation in PowerShell 7. Use the `Microsoft.Graph` module (v1.0) for scripts; `Microsoft.Graph.Beta` is a separate module and can change without notice.

```powershell
#Requires -Version 7.0
Install-Module Microsoft.Graph -Scope CurrentUser -Repository PSGallery

# Interactive, read-only, token kept in this process only
Connect-MgGraph -Scopes 'DeviceManagementManagedDevices.Read.All' -ContextScope Process
Get-MgContext | Select-Object AuthType, Scopes, TenantId

# Find the installed cmdlets instead of guessing names
Get-Command -Module 'Microsoft.Graph*' -Noun '*DeviceManagement*'

Disconnect-MgGraph
```

- For unattended jobs use a certificate or managed identity, never a secret in the script.
- Start with `.Read.All`. Grant `DeviceManagementManagedDevices.PrivilegedOperations.All` (user-impacting remote actions) separately and rarely.
- Multi Admin Approval applies to app-only Graph calls too. Turning it on can stop working automation, so inventory jobs first. See `references/admin-automation.md`.

## Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| App installs again every day | Detection never passes: wrong path, version, bitness, or no STDOUT | Run the detection rule in the same context; read `AppActionProcessor.log` |
| Detection script works by hand, "not detected" in Intune | No STDOUT text, STDERR output, or 32-bit host | Write one line on success, catch errors, set the bitness |
| Script reports success but nothing changed | Wrong context or bitness | Read `AgentExecutor.log`; check user/system and the 64-bit setting |
| Script fixed the setting once, then it drifted | Platform scripts run once | Move to a remediation or a configuration policy |
| Synced the device, app still missing | MDM sync is not an IME check-in | Sync from Company Portal or restart `IntuneManagementExtension` |
| Second app stuck after the first installs | Hard-reboot return code is pending | Restart; review return codes and restart behavior |
| Apps fail only during Autopilot | Win32 and LOB apps mixed | Repackage LOB as Win32 |
| Unmanaged-looking device passes Conditional Access | No compliance policy, default is Compliant | Assign policies, then set the default to Not compliant |
| Long-idle laptop suddenly blocked | Compliance validity period lapsed | Connect, sync, and confirm the state |
| Setting shows Conflict | Two configuration policies set it | Remove it from one; do not add a third |
| Policies applied, but nothing from the IME behind a proxy | User-only proxy, TLS inspection, or blocked WNS | Give SYSTEM a proxy path; exempt Intune endpoints from inspection |
| BitLocker unexpectedly suspended | The Intune device object of an Entra joined device was deleted | Resume protection; do not delete live device records as cleanup |
| Approved change never takes effect | Requester did not select Complete | Complete it within the request lifetime (requests expire after 3 days) |
| Admin sees too many objects | Role assignment has no scope tag, or permissions add up across assignments | Tag every assignment; review overlaps |

## Log-driven triage

Follow the evidence in this order. Do not reassign, re-enroll, or wipe until step 4 has named a cause.

1. **Scope.** One device, one group, or everyone? Check assignment, filter mode, and per-setting status in the portal.
2. **Identity.** Run `dsregcmd /status`. Confirm `AzureAdJoined`, `DomainJoined`, and `AzureAdPrt`.
3. **Channel.** For MDM payloads, open the MDM diagnostic report and the DeviceManagement event log. For IME payloads, go to the IME log folder.
4. **Component log.** Read the matching log at the time of the last check-in and find the first failure, not the last.
5. **Reproduce** in the same context and bitness, change one thing, trigger one check-in, and read the same log again.

```powershell
# Read-only first look on the affected device
$logs = 'C:\ProgramData\Microsoft\IntuneManagementExtension\Logs'
Get-Service -Name IntuneManagementExtension -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $logs -Filter *.log |
    Sort-Object LastWriteTime -Descending | Select-Object Name, LastWriteTime, Length
Select-String -Path "$logs\AppWorkload.log" -Pattern 'error|fail' | Select-Object -Last 20
dsregcmd /status
```

Log map, MDM report collection, and enrollment event IDs are in `references/troubleshooting.md`.

## Tenant hardening

1. Set devices with no compliance policy to Not compliant, after checking coverage.
2. Use Intune RBAC roles for daily work. Do not use Global Administrator or standing Intune Administrator; activate it temporarily with Privileged Identity Management.
3. Turn on Multi Admin Approval for scripts, apps, device actions, and role changes. A script assignment can run code as SYSTEM on every targeted device.
4. Remember that scope tags hide objects but do not restrict Intune Administrators.
5. Limit Graph apps to the permissions they use, and treat an app with script or app write access as tier-zero.
6. Replace standing local admin rights with Endpoint Privilege Management. Avoid broad Automatic elevation rules.
7. Treat antivirus exclusions for the IME content folders as a trade-off to record, not a default to copy.

## Official Vendor Sources

Cite and fetch only these domains for Intune; anything else needs owner vetting.

- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `github.com/microsoft`, `github.com/MicrosoftDocs`, `github.com/microsoftgraph`
- Key pages: https://learn.microsoft.com/en-us/intune/whats-new/, https://learn.microsoft.com/en-us/intune/device-management/tools/management-extension-windows, https://learn.microsoft.com/en-us/intune/app-management/deployment/add-win32, https://learn.microsoft.com/en-us/intune/device-security/compliance/overview

## Post-Quantum Cryptography (PQC)

As of 2026-12, the Intune pages reviewed make no post-quantum statement. This is a gap in the documentation read, not proof that support is absent.

- Microsoft Cloud PKI offers RSA 2048, 3072, and 4096 with SHA-2 only. Do not plan ML-DSA or ML-KEM certificates on it.
- Hybrid ML-KEM groups in Windows Schannel are off by default and apply to TLS 1.3 only. Client support says nothing about Intune service endpoints.
- Inventory long-lived certificates delivered by Intune first; they are the slowest to replace.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/apps-scripts-remediations.md`: Win32 packaging, detection, return codes, IME, scripts, remediations. Read before building or debugging any app or script.
- `references/troubleshooting.md`: log map, MDM reports, enrollment events, IME install failures. Read when something did not happen.
- `references/enrollment-autopilot.md`: enrollment methods, Autopilot comparison, co-management. Read when choosing how devices join.
- `references/policy-compliance-updates.md`: compliance, conflicts, baselines, filters, update settings, app protection levels. Read when designing policy.
- `references/admin-automation.md`: RBAC, scope tags, Multi Admin Approval, EPM, reports, licensing, Graph. Read for administration and automation.
- `references/encryption.md`: BitLocker, Cloud PKI, transport, PQC. Read for encryption, certificate, or proxy questions.
- `references/versions/2611.md`: changes in 2609 to 2611. Read when behavior or portal options changed recently.

## Sources

- https://learn.microsoft.com/en-us/intune/app-management/deployment/add-win32
- https://learn.microsoft.com/en-us/intune/app-management/deployment/troubleshoot-win32
- https://github.com/microsoft/Microsoft-Win32-Content-Prep-Tool/blob/master/README.md
- https://learn.microsoft.com/en-us/intune/device-management/tools/management-extension-windows
- https://learn.microsoft.com/en-us/intune/device-management/tools/run-powershell-scripts-windows
- https://learn.microsoft.com/en-us/intune/device-management/tools/deploy-remediations
- https://learn.microsoft.com/en-us/intune/device-security/compliance/overview
- https://learn.microsoft.com/en-us/intune/device-security/compliance/configure-noncompliance-actions
- https://learn.microsoft.com/en-us/intune/device-security/endpoint-security-policies
- https://learn.microsoft.com/en-us/intune/device-security/security-baselines/overview
- https://learn.microsoft.com/en-us/intune/device-configuration/settings-catalog/
- https://learn.microsoft.com/en-us/intune/fundamentals/filters/overview
- https://learn.microsoft.com/en-us/intune/fundamentals/zero-trust-deployment
- https://learn.microsoft.com/en-us/intune/fundamentals/licensing
- https://learn.microsoft.com/en-us/intune/fundamentals/endpoints
- https://learn.microsoft.com/en-us/intune/fundamentals/role-based-access-control/overview
- https://learn.microsoft.com/en-us/intune/fundamentals/role-based-access-control/scope-tags
- https://learn.microsoft.com/en-us/intune/fundamentals/role-based-access-control/multi-admin-approval
- https://learn.microsoft.com/en-us/intune/device-enrollment/windows/guide
- https://learn.microsoft.com/en-us/autopilot/device-preparation/compare
- https://learn.microsoft.com/en-us/intune/device-updates/windows/
- https://learn.microsoft.com/en-us/intune/device-updates/windows/manage-update-rings
- https://learn.microsoft.com/en-us/intune/epm/overview
- https://learn.microsoft.com/en-us/intune/cloud-pki/
- https://learn.microsoft.com/en-us/intune/intune-service/protect/encrypt-devices
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later
- https://learn.microsoft.com/en-us/windows/client-management/mdm-collect-logs
- https://learn.microsoft.com/en-us/windows/client-management/mdm-diagnose-enrollment
- https://github.com/MicrosoftDocs/microsoftgraph-docs-powershell/blob/main/microsoftgraph/docs-conceptual/installation.md
- https://github.com/MicrosoftDocs/microsoftgraph-docs-powershell/blob/main/microsoftgraph/docs-conceptual/authentication-commands.md
- https://github.com/microsoftgraph/microsoft-graph-docs-contrib/blob/main/concepts/permissions-reference.md

Fetched: 2026-12-24
