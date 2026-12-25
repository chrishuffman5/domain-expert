---
name: azure-key-vault
description: "Expert agent for Azure Key Vault and Azure Managed HSM. Covers keys (RSA, EC, oct-HSM), secrets, certificates, RBAC vs. access policies, soft-delete, purge protection, managed identity integration, and Key Vault references. WHEN: \"Azure Key Vault\", \"AKV\", \"Azure Managed HSM\", \"Key Vault secret\", \"Key Vault certificate\", \"key vault reference\", \"soft-delete\", \"purge protection\", \"Azure HSM\"."
license: MIT
---

# Azure Key Vault

This skill covers Azure Key Vault and Azure Managed HSM. It has deep knowledge of Key Vault object types, access models, lifecycle management, networking, and integration patterns across Azure services.

**Current service, as of December 2026:** Azure Key Vault (Standard, Premium) and Azure Key Vault Managed HSM. The stable control-plane API is `2026-02-01`, where **new vaults default to Azure RBAC**; existing vaults keep their access model. All control-plane API versions before `2026-02-01` retire on **February 27, 2027**: update SDKs, ARM/Bicep/Terraform, and use Azure CLI 2.90.0+ or Az PowerShell 16.3.0+. Set `enableRbacAuthorization` explicitly in templates. https://learn.microsoft.com/en-us/azure/key-vault/general/access-control-default

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Key operations** (create, wrap/unwrap, sign/verify, import) — Apply keys guidance
   - **Secret management** — Apply secrets guidance
   - **Certificate lifecycle** — Apply certificates guidance
   - **Access control** — RBAC vs. access policies guidance
   - **Architecture** — Load `references/architecture.md`
   - **Integration** — App Service, Functions, AKS, VM guidance below
   - **Compliance** — Load `references/architecture.md` for HSM/FIPS details

2. **Identify tier** — Standard (software-protected) vs. Premium (HSM-backed) vs. Managed HSM.

3. **Provide specific guidance** — Include Azure CLI, ARM/Bicep, or Terraform examples.

## Key Vault Object Types

### Keys

Cryptographic keys used for encrypt, decrypt, sign, verify, wrap, unwrap operations.

**Key types and allowed operations**:

| Type | Algorithms | Use Cases |
|---|---|---|
| RSA 2048/3072/4096 | RSA-OAEP, RSA-OAEP-256, PS256/384/512, RS256/384/512 | TDE, envelope encryption, signing |
| EC P-256/P-384/P-521/P-256K | ES256, ES384, ES512, ES256K | ECDSA signing |
| oct-HSM (Premium/MHSM only) | AES-KW, AES-GCM, AES-CBC, HS256/384/512 (128/192/256-bit keys) | Wrapping, encryption, HMAC |

**Software-protected** (Standard and Premium): FIPS 140-2 Level 1.

**HSM-protected** (Premium): shared HSM pool. New keys and versions use HSM Platform 2 (FIPS 140-3 Level 3); older versions may still be Platform 1 (FIPS 140-2 Level 2). Check the key's `hsmPlatform` attribute.

**Managed HSM**: Dedicated single-tenant HSM pool; FIPS 140-3 Level 3; HSM-protected keys only.

```bash
# Create RSA key (software)
az keyvault key create --vault-name MyVault --name my-key --kty RSA --size 2048

# Create RSA key (HSM-backed, Premium vault)
az keyvault key create --vault-name MyVaultPremium --name my-hsm-key --kty RSA-HSM --size 4096

# Key operations
az keyvault key encrypt --vault-name MyVault --name my-key --algorithm RSA-OAEP-256 --value "dGVzdA=="
az keyvault key decrypt --vault-name MyVault --name my-key --algorithm RSA-OAEP-256 --value "<ciphertext>"

# Import existing key (BYOK)
az keyvault key import --vault-name MyVault --name imported-key --pem-file mykey.pem
```

### Secrets

Arbitrary string values: connection strings, API keys, passwords.

```bash
# Set a secret
az keyvault secret set --vault-name MyVault --name db-password --value "s3cr3t"

# Set with expiry and content type
az keyvault secret set \
    --vault-name MyVault \
    --name api-key \
    --value "abc123" \
    --expires "2027-12-31T00:00:00Z" \
    --content-type "application/json"

# Get a secret
az keyvault secret show --vault-name MyVault --name db-password --query value -o tsv

# Get specific version
az keyvault secret show --vault-name MyVault --name db-password --version <version-id>

# List all versions
az keyvault secret list-versions --vault-name MyVault --name db-password

# Soft-delete a secret
az keyvault secret delete --vault-name MyVault --name db-password
# After soft-delete: can recover (purge protection window)
az keyvault secret recover --vault-name MyVault --name db-password
```

### Certificates

Full certificate lifecycle management: generation, renewal, import, and integration with DigiCert, GlobalSign, or self-signed/custom CA.

```bash
# Create self-signed certificate
az keyvault certificate create \
    --vault-name MyVault \
    --name my-cert \
    --policy "$(az keyvault certificate get-default-policy)"

# Create certificate with custom policy
az keyvault certificate create \
    --vault-name MyVault \
    --name tls-cert \
    --policy @cert-policy.json

# Import existing certificate (PFX)
az keyvault certificate import \
    --vault-name MyVault \
    --name imported-cert \
    --file mycert.pfx \
    --password "pfx-password"

# Download certificate (public cert only)
az keyvault certificate download --vault-name MyVault --name my-cert --file cert.pem

# Get certificate secret (includes private key, PEM format, accessible via secret API)
az keyvault secret show --vault-name MyVault --name my-cert --query value
```

**Certificate policy JSON**:
```json
{
  "issuerParameters": {
    "name": "Self"
  },
  "keyProperties": {
    "keyType": "RSA",
    "keySize": 2048,
    "exportable": true,
    "reuseKey": false
  },
  "secretProperties": {
    "contentType": "application/x-pkcs12"
  },
  "x509CertificateProperties": {
    "subject": "CN=my-service.internal.example.com",
    "subjectAlternativeNames": {
      "dnsNames": ["my-service.internal.example.com", "my-service"]
    },
    "validityInMonths": 12,
    "keyUsage": ["digitalSignature", "keyEncipherment"]
  },
  "lifetimeActions": [
    {
      "trigger": { "daysBeforeExpiry": 30 },
      "action": { "actionType": "AutoRenew" }
    }
  ]
}
```

## Access Control

### RBAC (Recommended)

Azure RBAC is the recommended access model and the default for new vaults from API `2026-02-01`. Assign roles at vault scope (one vault per application per environment). Resource group and subscription scope inherit; individual secret, key, or certificate scope is possible but only for exceptions such as a secret shared between applications.

**Built-in roles**:

| Role | Permissions |
|---|---|
| Key Vault Administrator | All data plane operations; cannot manage the vault resource or role assignments |
| Key Vault Certificates Officer | Certificates CRUD |
| Key Vault Crypto Officer | Keys CRUD + operations |
| Key Vault Crypto User | Key operations only (no CRUD) |
| Key Vault Secrets Officer | Secrets CRUD |
| Key Vault Secrets User | Secret get only (read value) |
| Key Vault Reader | Read metadata, no data access |
| Key Vault Crypto Service Encryption User | Read key metadata, wrapKey, unwrapKey (for Azure services) |
| Key Vault Certificate User | Read full certificate contents, including private key portion |
| Key Vault Purge Operator | Permanently delete soft-deleted vaults |
| Key Vault Data Access Administrator | Manage Key Vault data role assignments, constrained by ABAC condition |
| Key Vault Contributor | Control plane only; no data access, but can grant itself access on access-policy vaults |

```bash
# Enable RBAC on vault
az keyvault update --name MyVault --enable-rbac-authorization true

# Assign role to managed identity
az role assignment create \
    --role "Key Vault Secrets User" \
    --assignee-object-id $(az identity show -n my-identity -g my-rg --query principalId -o tsv) \
    --scope $(az keyvault show --name MyVault --query id -o tsv)
```

### Access Policies (Legacy)

Access policies are a flat model: one policy per identity, specifying which operations are permitted on keys, secrets, and certificates separately.

```bash
# Set access policy for a service principal
az keyvault set-policy \
    --name MyVault \
    --object-id <service-principal-object-id> \
    --secret-permissions get list \
    --key-permissions get decrypt \
    --certificate-permissions get list
```

**Migrate from access policies to RBAC**:
1. Enable RBAC: `az keyvault update --name MyVault --enable-rbac-authorization true`
2. Assign RBAC roles to all identities that had access policies
3. Validate access before removing access policies (access policies are ignored when RBAC is enabled)

## Soft-Delete and Purge Protection

### Soft-Delete

Soft-delete is **enabled by default** and cannot be disabled. When a vault or an object is deleted:
- It enters a soft-deleted state for a retention period (7-90 days, default 90)
- The object is not accessible but the name is reserved
- Can be recovered within the retention period

```bash
# Show soft-deleted secrets
az keyvault secret list-deleted --vault-name MyVault

# Recover a soft-deleted secret
az keyvault secret recover --vault-name MyVault --name my-secret

# Purge (permanently delete, only if purge protection is OFF)
az keyvault secret purge --vault-name MyVault --name my-secret
```

### Purge Protection

When enabled, purge operations are blocked for the full retention period — neither you nor Microsoft Support can purge. Required by many customer-managed-key integrations and compliance mandates.

```bash
# Enable purge protection (cannot be disabled)
az keyvault update --name MyVault --enable-purge-protection true
```

**Implications**: If you rotate keys or certificates, old versions cannot be purged immediately. Plan retention policy accordingly.

## Networking

### Private Endpoints

Access Key Vault only via private endpoint (recommended for production):

```bash
# Create private endpoint
az network private-endpoint create \
    --name vault-pe \
    --resource-group my-rg \
    --vnet-name my-vnet \
    --subnet private-endpoints \
    --private-connection-resource-id $(az keyvault show --name MyVault --query id -o tsv) \
    --group-id vault \
    --connection-name vault-connection
```

### Firewall Rules

Restrict to specific IPs or VNets when private endpoint is not used:

```bash
# Allow specific IP range
az keyvault network-rule add --name MyVault --ip-address 203.0.113.0/24

# Allow VNet subnet
az keyvault network-rule add --name MyVault \
    --vnet-name my-vnet --subnet app-subnet

# Set default action to deny (after adding rules)
az keyvault update --name MyVault --default-action Deny --bypass AzureServices
```

## Azure Service Integrations

### Managed Identity (Recommended)

Managed Identity eliminates credentials for Azure resources:

```bash
# Enable system-assigned managed identity on App Service
az webapp identity assign --name my-app --resource-group my-rg

# Get the principal ID
az webapp identity show --name my-app --resource-group my-rg --query principalId -o tsv

# Grant Key Vault Secrets User role
az role assignment create \
    --role "Key Vault Secrets User" \
    --assignee <principal-id> \
    --scope $(az keyvault show --name MyVault --query id -o tsv)
```

### Key Vault References (App Service / Azure Functions)

Reference Key Vault secrets directly in App Service application settings without code changes:

```
Syntax: @Microsoft.KeyVault(SecretUri=https://myvault.vault.azure.net/secrets/db-password/)

Or with specific version:
@Microsoft.KeyVault(SecretUri=https://myvault.vault.azure.net/secrets/db-password/abc123def456/)

Or using VaultName/SecretName syntax:
@Microsoft.KeyVault(VaultName=myvault;SecretName=db-password)
```

In Bicep:
```bicep
resource appSettings 'Microsoft.Web/sites/config@2022-09-01' = {
  name: 'appsettings'
  properties: {
    DB_PASSWORD: '@Microsoft.KeyVault(SecretUri=${keyVaultSecret.properties.secretUriWithVersion})'
  }
}
```

The App Service resolves the reference at runtime using the app's managed identity. If the identity lacks permission, the reference shows as `Secret reference not valid`.

### AKS / Kubernetes — Secrets Store CSI Driver

```yaml
# SecretProviderClass
apiVersion: secrets-store.csi.x-k8s.io/v1
kind: SecretProviderClass
metadata:
  name: azure-kv-secrets
spec:
  provider: azure
  parameters:
    usePodIdentity: "false"
    useVMManagedIdentity: "true"
    userAssignedIdentityID: "<client-id>"
    keyvaultName: "MyVault"
    objects: |
      array:
        - |
          objectName: db-password
          objectType: secret
          objectVersion: ""
        - |
          objectName: tls-cert
          objectType: certificate
          objectVersion: ""
    tenantId: "<tenant-id>"
  secretObjects:
  - secretName: db-credentials
    type: Opaque
    data:
    - objectName: db-password
      key: password
```

## Monitoring and Diagnostics

```bash
# Enable diagnostic settings (send to Log Analytics)
az monitor diagnostic-settings create \
    --name vault-diagnostics \
    --resource $(az keyvault show --name MyVault --query id -o tsv) \
    --workspace <log-analytics-workspace-id> \
    --logs '[{"category":"AuditEvent","enabled":true}]' \
    --metrics '[{"category":"AllMetrics","enabled":true}]'
```

Key Log Analytics queries:
```kusto
// All operations on Key Vault
AzureDiagnostics
| where ResourceType == "VAULTS"
| where OperationName != "VaultGet"
| project TimeGenerated, OperationName, ResultType, CallerIPAddress, identity_claim_oid_g

// Failed access (potential unauthorized access)
AzureDiagnostics
| where ResourceType == "VAULTS" and ResultType == "Unauthorized"
| summarize count() by CallerIPAddress, bin(TimeGenerated, 1h)

// Secret access audit
AzureDiagnostics
| where ResourceType == "VAULTS" and OperationName == "SecretGet"
| project TimeGenerated, requestUri_s, identity_claim_oid_g
```

## Official Vendor Sources
Cite and fetch only these domains for Azure Key Vault; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `microsoft.com`, `github.com/Azure`
- Key pages: https://learn.microsoft.com/en-us/azure/key-vault/keys/about-keys, https://learn.microsoft.com/en-us/azure/key-vault/general/security-features, https://learn.microsoft.com/en-us/azure/key-vault/managed-hsm/mhsm-control-data

## Post-Quantum Cryptography (PQC)

As of 2026-12, Key Vault and Managed HSM offer no ML-KEM, ML-DSA, or SLH-DSA key types. Microsoft documents oct-HSM AES-256 keys as quantum-resistant, and no hybrid PQ TLS is documented for vault endpoints. Microsoft's roadmap puts key and secret management in phase 2 of its quantum-safe program (early adoption by 2029, complete by 2033).

- Always prefer oct-HSM AES-256 wrapping over RSA-OAEP where the integration allows it. RSA-wrapped DEKs stored next to data are harvest-now-decrypt-later exposed.
- Track RSA-only CMK integrations (Storage, SQL TDE, Disk Encryption Sets) as accepted quantum risk. Never treat a larger RSA key as a PQC fix.
- Keep client SDK runtimes on PQ-capable TLS stacks (Go 1.24+, OpenSSL 3.5+, .NET 10). Never pin classical-only TLS groups, so clients negotiate hybrid automatically once Azure enables it.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, roadmap citations, verification probe, and interim hardening.

## Reference Files

- `references/architecture.md` — Key Vault internals: Standard vs. Premium vs. Managed HSM, soft-delete/purge mechanics, RBAC vs. access policy internals, network architecture, BYOK patterns, geo-redundancy, SLA details.
- `references/encryption.md` — Tier-by-tier key protection and FIPS levels, security domain, TLS 1.2/1.3 (Managed HSM terminates TLS in SGX), PQ status, actions and sources.
- `references/pqc-security.md` — Post-quantum exposure inventory (RSA wrap, BYOK, security domain), vendor PQC status and roadmap, TLS verification, interim hardening.
