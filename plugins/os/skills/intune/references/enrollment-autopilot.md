# Enrollment, Autopilot, and Co-management

## Windows enrollment methods

> Source: https://learn.microsoft.com/en-us/intune/device-enrollment/windows/guide

| Method | Ownership | Notes |
|---|---|---|
| Automatic enrollment | Personal or corporate | Some options need Entra ID P1/P2 |
| Automatic enrollment by Group Policy | Corporate | Needs Entra hybrid join and the policy to enable automatic MDM enrollment with default Entra credentials |
| Bulk enrollment | Corporate | |
| Windows Autopilot | Organization-owned only | Needs P1/P2 because it uses automatic enrollment |
| User enrollment | Mainly BYOD | No P1/P2; unsuited to shared or kiosk devices |
| Co-management | Configuration Manager estates | |

- Device enrollment manager (DEM) accounts do not work with Group Policy enrollment and do not apply to Autopilot.
- Tell BYOD users not to choose "Enroll only in device management". It skips Entra registration.
- Remove any other MDM enrollment first.
- An optional `EnterpriseEnrollment` CNAME in your domain saves users from typing the server name.
- Windows 10 is past end of support (2025-10-14). Intune still accepts it, but functionality is not guaranteed.

## Autopilot and device preparation

> Source: https://learn.microsoft.com/en-us/autopilot/device-preparation/compare

| | Autopilot | Device preparation |
|---|---|---|
| Modes | User-driven, pre-provisioned, self-deploying, existing devices | User-driven, automatic |
| Join | Entra join, Entra hybrid join | Entra join only |
| Device registration | Required | Not required |
| Apps during setup | Up to 100 | Check the live page; its limits are inconsistent |
| Scripts during setup | Not stated | Up to 10 PowerShell scripts |
| OS | Supported Windows 11 and Windows 10 | Windows 11 24H2+, or 23H2/22H2 with KB5035942+ |

Device preparation does not support pre-provisioning, self-deploying, existing devices, hybrid join, Autopilot Reset, Windows 10, HoloLens, Teams Rooms, DFCI, co-management, or blocking the desktop until user configuration applies.

- Do not plan to run both on one device. When migrating, decide per device population and keep the assignments separate.
- If the desktop appears before user policy is applied under device preparation, that is by design. Require compliance for access instead of relying on a blocked desktop.

## App mix during setup

> Source: https://learn.microsoft.com/en-us/intune/app-management/deployment/troubleshoot-win32

- Under Autopilot, mixing Win32 and LOB apps might fail installs. Repackage LOB MSIs as Win32.
- Under device preparation, mixing is supported.

## Co-management, Intune side

> Source: https://learn.microsoft.com/en-us/intune/device-management/tools/management-extension-windows

- For Win32 apps, move the Apps workload to Pilot Intune or Intune. Pilot applies to a subset, so check that the device is in it.
- PowerShell scripts run through the IME even while the Apps workload stays with Configuration Manager.
- The device must be Entra joined or hybrid joined.

> Source: https://learn.microsoft.com/en-us/intune/device-enrollment/windows/guide

- Tenant attach is a different option. It does not enroll devices.

## Apple enrollment

> Source: https://learn.microsoft.com/en-us/intune/whats-new/

- Automated Device Enrollment with user affinity must use Setup Assistant with modern authentication. See `versions/2611.md`.
- Apple protocol and Platform SSO questions belong to `macos-mdm-deployment` and `macos-platform-sso`.

## Sources

- https://learn.microsoft.com/en-us/intune/device-enrollment/windows/guide
- https://learn.microsoft.com/en-us/autopilot/device-preparation/compare
- https://learn.microsoft.com/en-us/intune/app-management/deployment/troubleshoot-win32
- https://learn.microsoft.com/en-us/intune/device-management/tools/management-extension-windows
- https://learn.microsoft.com/en-us/intune/whats-new/

Fetched: 2026-12-24
