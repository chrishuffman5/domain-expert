# Policy, Compliance, Filters, Updates, and App Protection

## Compliance settings

> Source: https://learn.microsoft.com/en-us/intune/device-security/compliance/overview

- Devices with no compliance policy are treated as Compliant by default. Change this when compliance gates access.
- Status validity period: default 30 days, range 1-120.
- Evaluation follows device check-in and policy refresh.
- Custom compliance with discovery scripts covers Windows, macOS, and Linux (Ubuntu Desktop 24.04/26.04 LTS, RHEL 9/10). On Windows the discovery script runs through the IME, so it follows IME timing unless you set its evaluation interval (15 minutes to 8 hours, from 2611).

## Noncompliance actions

> Source: https://learn.microsoft.com/en-us/intune/device-security/compliance/configure-noncompliance-actions

| Action | Platforms | Watch for |
|---|---|---|
| Mark noncompliant | All; always present | Day 0 by default; cannot be removed, only rescheduled |
| Send email | All | Uses the profile email address, not the UPN; no address means no mail; can take about 6 hours |
| Remote lock | Android, iOS/iPadOS, macOS | Not Windows |
| Add to retire list | Same, plus Windows | An admin must retire from Devices > Compliance > Retire noncompliant devices |
| Push notification | Android, iOS/iPadOS | Text is fixed and delivery is not guaranteed |

- Schedule: 0-365 days, in 0.25-day steps in the portal. Other decimals need Graph.
- Email, lock, retire list, and push do not work for devices managed by a compliance partner.
- Because email can take hours, do not schedule the first warning on the same day as the block.

## Precedence and conflicts

> Source: https://learn.microsoft.com/en-us/intune/device-security/endpoint-security-policies

- Use endpoint security policies for targeted security, baselines for broad defaults, and the settings catalog for everything else.
- Compliance beats configuration. The most restrictive compliance policy wins. Conflicts between configuration policies are left unresolved.

> Source: https://learn.microsoft.com/en-us/intune/device-configuration/settings-catalog/

- Not configured means "Intune does not manage this". It is not "off".
- Find conflicts in per-setting status and Devices > Monitor > Assignment failures.
- Windows catalog policies can be exported and imported as JSON. Use that for source control. Assignments are not carried over by Duplicate, so recheck them on any copy.

## Security baselines

> Source: https://learn.microsoft.com/en-us/intune/device-security/security-baselines/overview

- A new baseline version makes older profiles read-only for settings. You can still edit name and assignments, but not create new profiles on the old version.
- Pilot a baseline before broad use, and never assign it alongside an endpoint security policy that sets the same values.
- CIS and STIG audit baselines report only; they do not enforce.

## Assignment filters

> Source: https://learn.microsoft.com/en-us/intune/fundamentals/filters/overview

- Limits: 200 per tenant, 3,072 characters each.
- Modes per assignment: none, Include filtered devices, Exclude filtered devices.
- Managed-app filters work only with app protection and app configuration policies.
- Evaluation happens at enrollment and each check-in. A property that changes later takes effect at the next check-in, so a filter can also remove a device from scope.

## Windows update rings

> Source: https://learn.microsoft.com/en-us/intune/device-updates/windows/ref-update-ring-settings

| Setting | Range or recommendation |
|---|---|
| Quality update deferral | 0-30 days |
| Feature update deferral | 0-365 days |
| Deadline | 0-30 days; quality: 0 or 1 recommended |
| Grace period | 0-7 days; quality: 1-2 recommended |
| Auto reboot before deadline | Yes recommended for feature updates |
| Feature update uninstall period | 2-60 days |

- If you choose a scheduled install without a time, updates install at 3 AM, followed by a 15-minute restart countdown.
- Add deferral, deadline, and grace together when you state "patched by" dates to auditors.

> Source: https://learn.microsoft.com/en-us/windows/deployment/update/waas-wufb-csp-mdm

- Pause lasts up to 35 days from its start date, then ends. It is not a permanent block.

> Source: https://learn.microsoft.com/en-us/intune/device-updates/windows/manage-update-rings

- LTSC gets quality updates only; feature-update ring controls do not apply.
- Deleting a ring leaves its settings on devices. Assign the replacement ring first.
- Autopatch may create and maintain rings itself. Do not normally add custom rings to Autopatch devices.

> Source: https://learn.microsoft.com/en-us/intune/device-updates/windows/

- Feature, quality, and driver policies need Autopatch entitlement and an Entra joined or hybrid joined device.
- Diagnostic data must be at least Required, and the Microsoft Account Sign-In Assistant service must be enabled.

## App protection without enrollment

> Source: https://learn.microsoft.com/en-us/intune/fundamentals/deploy-protect-apps-step-2

- App protection on unenrolled devices cannot deploy apps, certificates, or Wi-Fi/VPN settings. If the user needs those, the device must enroll.

> Source: https://learn.microsoft.com/en-us/intune/app-management/protection/data-protection-framework

| Level | Use for | Key additions |
|---|---|---|
| 1 | Minimum for everyone | Encrypt org data, PIN (4+ digits), 5 attempts then reset, 30-minute recheck, block rooted/jailbroken, wipe after 90 days offline |
| 2 | Sensitive data | Send data to managed apps only, block org backup, restrict save-as and paste, block Android screen capture, wipe after 30 days offline |
| 3 | High-risk users | Receive data from managed apps only, block printing and third-party keyboards, 6-digit complex PIN, wipe rooted/jailbroken |

- Roll out Level 2 to a pilot first. Its paste and save restrictions change how people work.
- Do not apply Level 3 wipe conditions to a broad group.

## Sources

- https://learn.microsoft.com/en-us/intune/device-security/compliance/overview
- https://learn.microsoft.com/en-us/intune/device-security/compliance/configure-noncompliance-actions
- https://learn.microsoft.com/en-us/intune/device-security/endpoint-security-policies
- https://learn.microsoft.com/en-us/intune/device-configuration/settings-catalog/
- https://learn.microsoft.com/en-us/intune/device-security/security-baselines/overview
- https://learn.microsoft.com/en-us/intune/fundamentals/filters/overview
- https://learn.microsoft.com/en-us/intune/device-updates/windows/
- https://learn.microsoft.com/en-us/intune/device-updates/windows/ref-update-ring-settings
- https://learn.microsoft.com/en-us/intune/device-updates/windows/manage-update-rings
- https://learn.microsoft.com/en-us/windows/deployment/update/waas-wufb-csp-mdm
- https://learn.microsoft.com/en-us/intune/fundamentals/deploy-protect-apps-step-2
- https://learn.microsoft.com/en-us/intune/app-management/protection/data-protection-framework

Fetched: 2026-12-24
