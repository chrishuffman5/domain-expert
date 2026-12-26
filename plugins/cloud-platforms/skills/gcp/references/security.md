# GCP Security Reference

> Prices are us-central1 list prices, on demand unless noted. Each priced section names the date and the Google page it was read from. Monthly figures are hourly rates x 730. Recheck before quoting.

## 1. IAM (Identity and Access Management)

### Resource Hierarchy

```
Organization (domain-level)
  └── Folders (business units, teams, environments)
      └── Projects (billing boundary, resource container)
          └── Resources (VMs, buckets, datasets)
```

- IAM policies **inherit down** the hierarchy. Org policies apply to all folders, projects, resources.
- **Deny policies:** Explicitly deny permissions (override allows). Evaluated before allow policies.
- Cannot grant permissions at a lower level that were denied higher.

### IAM Components

- **Members:** Google accounts, service accounts, groups, Workspace domains, Cloud Identity domains.
- **Roles:** Collections of permissions. Three types:
  - **Basic:** Owner, Editor, Viewer. Overly broad -- avoid in production.
  - **Predefined:** Granular, service-specific (e.g., `roles/bigquery.dataViewer`). Preferred.
  - **Custom:** Define your own permission set (unique GCP granularity).
- **Policy binding:** Member + role, optionally scoped with IAM Conditions (time, resource attributes).

### Service Accounts

Machine identities for services and applications:
- **User-managed** (you create) and **default** (auto-created; may hold Editor). Organizations created on or after May 3, 2024 enforce `constraints/iam.automaticIamGrantsForDefaultServiceAccounts`; enforcing it elsewhere does not remove existing Editor grants, so remove those.
- **Key-based auth (JSON key file):** Avoid. Key management burden, rotation risk, leak exposure.
- **Workload Identity Federation:** Preferred. Authenticate external workloads (AWS, Azure, GitHub Actions, OIDC/SAML) without keys.
- **Workload Identity Federation for GKE:** Grants IAM roles to Kubernetes service account principals, or lets them impersonate Google service accounts.
- **Service account impersonation:** Short-lived credentials, no key management.

### Organization Policies

Constraints enforced across hierarchy:
- Restrict VM external IPs, resource locations, OS login, service account key creation.
- Custom constraints with CEL expressions.
- Override at folder/project level if policy allows.

---

## 2. VPC Service Controls

Security perimeter around GCP resources to prevent data exfiltration:
- Define perimeter: resources inside communicate freely. Outside access blocked unless allowed.
- Access levels: specific IP ranges, device posture, identity attributes.
- Audit mode (dry run): test without enforcing.
- Protects against: compromised credentials exporting data, unauthorized API access, insider threats.
- For: regulated industries (finance, healthcare) where data must stay in designated projects.

---

## 3. Secret Manager

Centralized secret storage with versioning and access control:
- Automatic replication (multi-region) or user-managed.
- IAM-based access control (per-secret granularity).
- Every access logged in Cloud Audit Logs.
- Rotation: manual, or automated by handling Pub/Sub rotation notifications with Cloud Run functions.
- Free tier: 6 active versions, 10K access operations per month.
- Pricing: $0.03/10K access + $0.06/active secret version/month. As of 2026-12-26: https://cloud.google.com/secret-manager/pricing
- Secret versions: immutable, enable/disable/destroy independently.

---

## 4. Security Command Center (SCC)

### Standard Tier (no additional charge)

- Basic posture management for Google Cloud, activated at organization level.
- Limited versions of Security Health Analytics, vulnerability assessment, Compliance Manager, AI Protection, and data security posture management.

### Premium Tier (pay-as-you-go or subscription; project or organization)

- Event Threat Detection (crypto mining, IAM anomalies, data exfiltration).
- Container Threat Detection (suspicious GKE behavior).
- VM Threat Detection (kernel-level attacks).
- Compliance monitoring (CIS, PCI DSS, OWASP, NIST 800-53).
- Attack path simulation.

### Enterprise Tier (deprecated)

Do not adopt: it shuts down May 21, 2027, and remaining organizations move to Premium. It covers AWS and Azure and integrates Google Security Operations (formerly Chronicle) SIEM/SOAR, so plan that coverage separately.

---

## 5. Cloud KMS (Key Management)

> Prices as of 2026-12-26: https://cloud.google.com/kms/pricing

| Protection | Key Version $/mo | Operation $/10K |
|-----------|-----------------|-----------------|
| Software | $0.06 | $0.03 |
| Cloud HSM (FIPS 140-2 L3) | $1.00 (AES-256, HMAC, RSA 2048); $2.50 for the first 2,000 RSA 3072/4096 and EC versions, then $1.00 | $0.03 (AES-256, HMAC, RSA 2048); $0.15 (RSA 3072/4096, EC) |
| External (Cloud EKM) | $3.00 | $0.03 |

- CMEK: use KMS keys with GCP services (BigQuery, GCS, Compute Engine).
- Autokey: auto-create and manage CMEK keys per resource (reduces sprawl).

---

## 6. Identity-Aware Proxy (IAP)

Context-aware access to applications without VPN:
- Verify user identity and context (device, IP, time) before access.
- Integrates with Cloud Load Balancing, App Engine, Cloud Run.
- BeyondCorp zero-trust implementation.
- **No additional charge** for IAP itself.

---

## 7. Data Protection

- **Encryption at rest:** Default (Google-managed), CMEK, CSEK (customer-supplied raw key).
- **Encryption in transit:** TLS for all APIs. BoringSSL for inter-service on Google's network.
- **Confidential Computing:** Confidential VMs (AMD SEV), Confidential GKE Nodes (memory encrypted at hardware level).
- **DLP (Sensitive Data Protection):** Discover, classify, redact sensitive data. Per GiB after the first free GiB each month: storage inspection $1.00 falling to $0.60; content API inspection $3.00 falling to $2.00; content de-identification $2.00 falling to $1.00. As of 2026-12-26: https://cloud.google.com/sensitive-data-protection/pricing

---

## 8. Audit and Compliance

- **Cloud Audit Logs:** Admin Activity (always on, free), Data Access (opt-in, billable), System Event, Policy Denied.
- **Access Transparency:** Logs of Google admin access to your data (Enterprise feature).
- **Compliance certifications:** SOC 1/2/3, ISO 27001/27017/27018, PCI DSS, HIPAA (BAA), FedRAMP, HITRUST.
- **Assured Workloads:** Automated compliance for regulated workloads (IL4, CJIS, ITAR).
