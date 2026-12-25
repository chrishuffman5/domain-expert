# Administration, Approval, Privilege, and Automation

## RBAC

> Source: https://learn.microsoft.com/en-us/intune/fundamentals/role-based-access-control/overview

- A role assignment has three parts: admin groups (who), scope groups (whom they can target), and scope tags (which objects they see). Check all three when access looks wrong.
- Permissions from several assignments add up, and can reach further across scope tags than intended. An opt-in preview keeps permissions within each assignment.
- Built-in roles cannot be edited. Create a custom role to narrow one.
- Only the Intune Role Administrator role can assign permissions to admins. Treat it as highly privileged.
- Entra Global Administrator and Intune Administrator have full read/write. Security Administrator is read-only except in the Endpoint Security node.
- In Graph and PowerShell, Intune Administrator appears as "Intune Service Administrator".

## Scope tags

> Source: https://learn.microsoft.com/en-us/intune/fundamentals/role-based-access-control/scope-tags

- Limit: 100 tags per role and per object.
- An assignment with no scope tag sees everything.
- New objects get all of the creator's tags. Volume-purchased apps inherit the token's tags.
- Automatic device tagging overwrites manual tags. Choose one method.
- Autopilot devices, corporate device identifiers, compliance locations, and Jamf devices do not support tags. Do not promise tenant separation for them.

## Multi Admin Approval

> Source: https://learn.microsoft.com/en-us/intune/fundamentals/role-based-access-control/multi-admin-approval

- Create one access policy per protected type: apps (not app protection), compliance policies, settings catalog policies, device actions (wipe, retire, delete), RBAC, Windows scripts, and tenant configuration.
- Approvers must be direct members of a security group. That group must be in an Intune role assignment and have Read on the resource; otherwise members are removed. Do not use nested, mail-enabled, or Microsoft 365 groups.
- Nobody can approve their own request, so you need at least two admin accounts.
- After approval, the requester must select **Complete**. There are no notifications, so agree on a channel for them.
- Unprocessed requests expire after 3 days. Only one request per object can be pending.
- An RBAC access policy can deadlock. Recover by deleting the Role access policy, waiting 3-5 minutes, fixing the group, and recreating it. Test approval before adding this type.
- Both delegated and app-only Graph calls are covered. Up to 50 app exclusions per policy are possible for app authentication. An excluded app bypasses the control, so keep the list short.

## Endpoint Privilege Management

> Source: https://learn.microsoft.com/en-us/intune/epm/overview

| Elevation type | Use when |
|---|---|
| Automatic | Tightly identified, trusted files only; broad rules are high impact |
| User confirmed | Default choice for known tools; can ask for justification or authentication |
| Support approved | Unknown or occasional requests |
| Elevate as current user | Only when the virtual account fails; larger attack surface |
| Deny | Files that must never elevate |

- Two policies are needed: elevation settings (installs the client) and elevation rules. Rules alone do nothing on a device without the client.
- Supported files are `.exe`, `.msi`, and `.ps1`. Most elevations use a virtual account, so user-profile paths and mapped resources can differ. Users are not added to local Administrators.
- Start with reporting to learn what users elevate, then write rules, then remove admin rights.
- EPM needs its own entitlement.

## Reporting

> Source: https://learn.microsoft.com/en-us/intune/device-management/reports/overview

- Compliance trend history covers 30 days, and the device actions report 180 days. Send data to Log Analytics, Event Hubs, or Storage through diagnostic settings if you need more. This requires an Azure subscription.
- Read Only Operator is the least privileged role for reports.
- For bulk extracts, use the Graph export jobs API rather than paging through portal views.

> Source: https://learn.microsoft.com/en-us/intune/privacy/data-handling/data-storage-processing

- Audit logs are kept for up to two years.

## Licensing traps

> Source: https://learn.microsoft.com/en-us/intune/fundamentals/licensing

- Device-only licenses suit userless devices such as self-deploying Autopilot and Android dedicated. They exclude app protection, Conditional Access, and user-based features.
- Unlicensed admin access is on by default in tenants created after July 2021. Allowing it in an older tenant cannot be undone.
- Groups for unlicensed admins are limited to 1,000 members, cannot be nested, and can take up to 48 hours to apply.
- Bundle contents changed in 2026. Confirm EPM, Cloud PKI, Remote Help, and Advanced Analytics entitlement in the tenant before you design around them.

## Graph PowerShell authentication

> Source: https://github.com/MicrosoftDocs/microsoftgraph-docs-powershell/blob/main/microsoftgraph/docs-conceptual/installation.md

- Use PowerShell 7 or later. `Microsoft.Graph` is v1.0 and `Microsoft.Graph.Beta` is beta. They install separately.
- With the default Microsoft Graph Command Line Tools app, use module 2.37.0 or later because interactive sign-in changed.

> Source: https://github.com/MicrosoftDocs/microsoftgraph-docs-powershell/blob/main/microsoftgraph/docs-conceptual/authentication-commands.md

```powershell
#Requires -Version 7.0
# Unattended: certificate already in the certificate store
$params = @{
    ClientId              = $env:GRAPH_CLIENT_ID
    TenantId              = $env:GRAPH_TENANT_ID
    CertificateThumbprint = $env:GRAPH_CERT_THUMBPRINT
}
Connect-MgGraph @params
if ((Get-MgContext).AuthType -ne 'AppOnly') { throw 'Expected app-only sign-in' }

# On an Azure host with a managed identity, use this instead:
# Connect-MgGraph -Identity
```

- The token cache persists for the current user. Pass `-ContextScope Process` on shared machines, and run `Disconnect-MgGraph` at the end.
- Use `-Environment` for national clouds, for example `USGov`.
- For delegated access, use a dedicated app registration with "Assignment required" set to Yes, so consent is not open to every user.

> Source: https://github.com/MicrosoftDocs/microsoftgraph-docs-powershell/blob/main/microsoftgraph/docs-conceptual/app-only.md

- App-only access needs an app registration, the uploaded public certificate, and admin consent.

## Permission scopes

> Source: https://github.com/microsoftgraph/microsoft-graph-docs-contrib/blob/main/concepts/permissions-reference.md

Each scope has a `.Read.All` and a `.ReadWrite.All` form:

| Scope prefix | Covers |
|---|---|
| `DeviceManagementManagedDevices` | Managed devices |
| `DeviceManagementConfiguration` | Device configuration and policies |
| `DeviceManagementApps` | Apps |
| `DeviceManagementScripts` | Scripts |
| `DeviceManagementServiceConfig` | Service configuration |
| `DeviceManagementRBAC` | Roles |
| `DeviceManagementCloudCA` | Cloud PKI |

- `DeviceManagementManagedDevices.PrivilegedOperations.All` covers user-impacting remote actions. Keep it out of reporting apps.
- Write access to apps or scripts means code execution on endpoints. Review those apps like domain admin accounts.

> Source: https://learn.microsoft.com/en-us/graph/api/resources/intune-graph-overview

- The tenant still needs Intune licensing for Graph calls to work.

## Sources

- https://learn.microsoft.com/en-us/intune/fundamentals/role-based-access-control/overview
- https://learn.microsoft.com/en-us/intune/fundamentals/role-based-access-control/scope-tags
- https://learn.microsoft.com/en-us/intune/fundamentals/role-based-access-control/multi-admin-approval
- https://learn.microsoft.com/en-us/intune/epm/overview
- https://learn.microsoft.com/en-us/intune/device-management/reports/overview
- https://learn.microsoft.com/en-us/intune/privacy/data-handling/data-storage-processing
- https://learn.microsoft.com/en-us/intune/fundamentals/licensing
- https://github.com/MicrosoftDocs/microsoftgraph-docs-powershell/blob/main/microsoftgraph/docs-conceptual/installation.md
- https://github.com/MicrosoftDocs/microsoftgraph-docs-powershell/blob/main/microsoftgraph/docs-conceptual/authentication-commands.md
- https://github.com/MicrosoftDocs/microsoftgraph-docs-powershell/blob/main/microsoftgraph/docs-conceptual/app-only.md
- https://github.com/microsoftgraph/microsoft-graph-docs-contrib/blob/main/concepts/permissions-reference.md
- https://learn.microsoft.com/en-us/graph/api/resources/intune-graph-overview

Fetched: 2026-12-24
