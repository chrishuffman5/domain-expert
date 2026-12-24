# Fabric Access Control, Network Isolation and Audit

Encryption is in `encryption.md`.

## Workspace roles

> Source: https://learn.microsoft.com/en-us/fabric/fundamentals/roles-workspaces

| Role | Key capability |
|---|---|
| Admin | Delete workspace, manage admins, workspace identity, connect Git |
| Member / Contributor | Create and modify items; not restricted by OneLake security |
| Viewer | Reads through SQL endpoints (`ReadData`), not OneLake APIs or Spark (`ReadAll`) |

- Assign roles to Entra security groups.
- A Viewer can still read notebook, pipeline and KQL content and see run output. Keep secrets out of notebooks.

## OneLake security

> Source: https://learn.microsoft.com/en-us/fabric/onelake/security/get-started-security

- Control plane: workspace roles and item permissions. Data plane: OneLake security roles, which are grant-only and cover folders, tables, schemas, RLS and CLS.
- Item permissions: `Read` (metadata), `ReadData` (SQL in delegated mode), `ReadAll` (OneLake, through `DefaultReader`), `Write`.
- Shortcuts with OneLake security need the tenant setting "Users can access data stored in OneLake with apps external to Fabric".
- Enforcement by authorized third-party engines is preview.

> Source: https://learn.microsoft.com/en-us/fabric/onelake/security/data-access-control-model

- `ReadWrite` roles cannot carry RLS or CLS.
- An engine that cannot apply the filter is **blocked**, not given unfiltered data. Unexpected denials can come from this rule.
- Limits: 250 roles per item (support can raise to 1,000), 500 members and 500 permissions per role.
- Role changes take about 5 minutes. Group membership takes about 1 hour, plus up to 1 hour of engine caching. Do not rely on group removal for urgent revocation.
- Distribution lists do not resolve in the SQL endpoint. Use security groups.
- Do not give a user two roles that expose different columns of one table when RLS also applies. That combination is unsupported.

## SQL analytics endpoint identity modes

> Source: https://learn.microsoft.com/en-us/fabric/onelake/security/sql-analytics-endpoint-onelake-security

| | Delegated (default for new endpoints) | User identity |
|---|---|---|
| Reads OneLake as | Item owner | Calling user |
| Table access from | SQL `GRANT`, RLS, CLS, masking | OneLake security roles |
| SQL `GRANT` on tables | Yes | Not allowed |
| SQL `GRANT` on views, procedures, functions | Yes | Yes |
| Dynamic data masking | Yes | Not supported by OneLake security |

- Before switching: script inline TVFs and scalar functions, because the switch removes them. Plan an outage, because every SQL endpoint in the workspace is briefly unavailable.
- The lakehouse owner must be Admin, Member or Contributor, or security is not applied. Check this when an owner leaves.
- In delegated mode, a cached token delays changes to the owner's permissions, and shortcuts to tables with RLS or CLS are blocked.
- Changing a shortcut target briefly puts the database in single-user mode.
- Do not edit `OLS_` roles; the system manages them.

## Warehouse permissions

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/sql-granular-permissions

- Connecting needs a workspace role or item `Read`. For least privilege, share the item with `Read` only and grant objects in T-SQL.
- `GRANT` or `DENY` creates the user. Custom roles and object-level permissions work.

```sql
CREATE ROLE sales_reader;
GRANT SELECT ON OBJECT::dbo.FactSales TO sales_reader;
```

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/security

- RLS, CLS, object-level security and masking are enforced only at the TDS endpoint, not on direct OneLake access.

## OneLake SAS

> Source: https://learn.microsoft.com/en-us/fabric/onelake/onelake-shared-access-signature-overview

- User-delegation SAS only, maximum lifetime 1 hour, scoped to a folder or file within an item.
- The tenant setting is on by default; the workspace setting is off. Leave the workspace setting off unless you need it.
- SAS creation cannot be observed. The delegation key request is audited (`generateonelakeudk`), and use appears in OneLake diagnostics.

## Inbound network controls

> Source: https://learn.microsoft.com/en-us/fabric/security/security-private-links-overview

- Tenant-level Private Link pairs with "Block Public Internet Access". Check these losses first: Copilot, cross-tenant OneLake shortcuts and sharing, publish to web, email subscriptions, some report exports.
- Eventhouse under tenant Private Link loses OneLake ingestion, queued ingestion, pipeline connections and T-SQL querying.

> Source: https://learn.microsoft.com/en-us/fabric/security/security-workspace-level-private-links-overview

- Workspace-level links use per-workspace FQDNs: `https://{wsid-no-dashes}.z{first2}.{w.api|c|onelake|dfs|blob}.fabric.microsoft.com`.
- The warehouse name, `{guid}-{guid}.z{xy}.datawarehouse.fabric.microsoft.com`, is **not** in the private endpoint DNS configuration. Add the record yourself.
- Create and test the private endpoint before restricting public access. Otherwise the workspace is unreachable until an admin reverts the communication policy through the API.

> Source: https://learn.microsoft.com/en-us/fabric/security/security-workspace-level-firewall-overview

- Workspace IP firewall rules allow-list inbound public IPs only.

> Source: https://learn.microsoft.com/en-us/fabric/security/security-conditional-access

- Entra Conditional Access applies to all Fabric requests.

## Outbound network controls

> Source: https://learn.microsoft.com/en-us/fabric/security/workspace-outbound-access-protection-overview

- Outbound access protection blocks all outbound traffic from a workspace. Exceptions use managed private endpoints (Spark, OneLake) or data connection rules (Data Factory, mirrored databases).
- Needs an F SKU (not a trial) and a region that supports Data Engineering. Unsupported items block enablement. Re-register `Microsoft.Network` on the subscription.
- Audit all workspaces with the admin API "Workspaces - List Networking Communication Policies".

> Source: https://learn.microsoft.com/en-us/fabric/cicd/cicd-security

- It also blocks Git until an admin allows it. Branched-out workspaces do **not** inherit it, so enable it again on each one.

> Source: https://learn.microsoft.com/en-us/fabric/security/security-managed-private-endpoints-overview

- Workspace admins create managed private endpoints for Data Engineering items and Eventstream (preview).

> Source: https://learn.microsoft.com/en-us/fabric/security/security-trusted-workspace-access

- To reach a firewalled ADLS Gen2 or Blob account, use the workspace identity with a resource instance rule (created only through ARM or PowerShell) or the trusted-services exception. F SKU only. It covers shortcuts, pipelines and T-SQL `COPY`.

## Service principals

> Source: https://learn.microsoft.com/en-us/fabric/admin/service-admin-portal-developer

- Restrict "Service principals can call Fabric public APIs" and "Service principals can create workspaces, connections, and deployment pipelines" to security groups.

## Audit and retention

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/sql-audit-logs

- Warehouse SQL audit is **off by default**. It writes `.XEL` files to the warehouse Audit folder; query them with `sys.fn_get_audit_file_v2`.
- Grant readers `VIEW DATABASE SECURITY AUDIT`.
- Heavy load can drop events, and deleting the warehouse deletes the logs. SQL endpoint audits do not capture DML.

> Source: https://learn.microsoft.com/en-us/fabric/onelake/onelake-diagnostics-overview

- OneLake diagnostics writes JSON access logs to a lakehouse in the same capacity. It can take 1 hour to start. Immutability cannot be changed once applied. Control-plane changes are in the Fabric audit log instead.

> Source: https://learn.microsoft.com/en-us/fabric/admin/workspace-retention

- Deleted collaborative workspaces are kept 7 days by default, configurable from 7 to 90.

> Source: https://learn.microsoft.com/en-us/fabric/security/security-lockbox

- Customer Lockbox is available for Fabric.

## Hardening checklist

1. Give consumers Viewer or item `Read`, never Contributor.
2. Edit or remove `DefaultReader`, and review every `ReadAll` grant.
3. Decide the endpoint identity mode per workspace before building functions on it.
4. Turn on Warehouse SQL audit and OneLake diagnostics; copy audit logs out of the warehouse.
5. Restrict service principal tenant settings to security groups.
6. Create private endpoints and DNS, test them, then block public access.
7. Re-apply outbound protection to every branched-out workspace.

## Sources

- https://learn.microsoft.com/en-us/fabric/fundamentals/roles-workspaces
- https://learn.microsoft.com/en-us/fabric/onelake/security/get-started-security
- https://learn.microsoft.com/en-us/fabric/onelake/security/data-access-control-model
- https://learn.microsoft.com/en-us/fabric/onelake/security/sql-analytics-endpoint-onelake-security
- https://learn.microsoft.com/en-us/fabric/data-warehouse/sql-granular-permissions
- https://learn.microsoft.com/en-us/fabric/data-warehouse/security
- https://learn.microsoft.com/en-us/fabric/onelake/onelake-shared-access-signature-overview
- https://learn.microsoft.com/en-us/fabric/security/security-private-links-overview
- https://learn.microsoft.com/en-us/fabric/security/security-workspace-level-private-links-overview
- https://learn.microsoft.com/en-us/fabric/security/security-workspace-level-firewall-overview
- https://learn.microsoft.com/en-us/fabric/security/security-conditional-access
- https://learn.microsoft.com/en-us/fabric/security/workspace-outbound-access-protection-overview
- https://learn.microsoft.com/en-us/fabric/cicd/cicd-security
- https://learn.microsoft.com/en-us/fabric/security/security-managed-private-endpoints-overview
- https://learn.microsoft.com/en-us/fabric/security/security-trusted-workspace-access
- https://learn.microsoft.com/en-us/fabric/admin/service-admin-portal-developer
- https://learn.microsoft.com/en-us/fabric/data-warehouse/sql-audit-logs
- https://learn.microsoft.com/en-us/fabric/onelake/onelake-diagnostics-overview
- https://learn.microsoft.com/en-us/fabric/admin/workspace-retention
- https://learn.microsoft.com/en-us/fabric/security/security-lockbox

Fetched: 2026-12-24
