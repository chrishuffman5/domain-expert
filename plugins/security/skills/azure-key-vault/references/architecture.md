# Azure Key Vault — Architecture Internals

Deep reference covering Key Vault tiers, Managed HSM, soft-delete/purge mechanics, RBAC vs. access policies internals, networking, BYOK patterns, and geo-redundancy.

---

## Vault Tiers

### Standard Tier

- Keys protected by software (FIPS 140-2 Level 1)
- Suitable for most development and non-regulated workloads
- RSA 2048/3072/4096, EC P-256/P-384/P-521/P-256K
- No oct (symmetric) key type

### Premium Tier

- Keys optionally protected by shared HSM; new keys and versions are FIPS 140-3 Level 3 (HSM Platform 2), older versions may be FIPS 140-2 Level 2 (Platform 1)
- Add `-HSM` suffix to key type to request HSM protection: `RSA-HSM`, `EC-HSM`
- oct-HSM (AES symmetric keys) available in Premium and Managed HSM only
- Suitable for workloads requiring HSM-backed keys

### Azure Managed HSM

Dedicated single-tenant HSM pool:
- FIPS 140-3 Level 3 certified
- Keys never leave the HSM in plaintext
- Full administrative control: you manage the security domain
- For workloads that require single-tenant key custody
- Multi-region: add regions to an HSM with `az keyvault region add`
- HSM pool: 3 HSM instances (2 needed for quorum operations)

**Security domain**: When provisioning a Managed HSM, a security domain is downloaded — a JSON file encrypted with your administrator keys that contains the key material necessary to recover the HSM. Store this securely offline.

```bash
# Provision Managed HSM
az keyvault create \
    --hsm-name MyManagedHSM \
    --resource-group my-rg \
    --location eastus \
    --administrators $(az ad signed-in-user show --query id -o tsv) \
    --sku Standard_B1

# Download security domain (one-time, requires quorum of signers)
az keyvault security-domain download \
    --hsm-name MyManagedHSM \
    --sd-wrapping-keys cert1.pem cert2.pem cert3.pem \
    --sd-quorum 2 \
    --security-domain-file security-domain.json
```

---

## Soft-Delete Internals

### Lifecycle States

```
Active Object
  │
  │ (delete operation)
  ▼
Soft-Deleted (retention period: 7-90 days)
  │              │
  │ (recover)    │ (purge, if purge protection OFF)
  ▼              ▼
Active         Permanently Deleted
```

### Storage Behavior

When an object is soft-deleted:
- Its name is reserved — you cannot create a new object with the same name
- It is moved to a "deleted" container, still encrypted and stored
- The deleted object is accessible via the `-deleted` variants of the CLI commands
- After retention period expires: automatically purged (permanently deleted)

### Vault-Level Soft-Delete

If a Key Vault itself is deleted:
- It enters a soft-deleted state for the vault's retention period (7-90 days, set at creation, default 90)
- The vault name stays reserved until the vault is purged or the period expires
- Recover: `az keyvault recover --name MyVault`
- After recovery, all secrets/keys/certs that were in the vault are restored

**Name collision**: This is a common operational issue. If a CI pipeline creates and deletes vaults with the same name, the next create will fail because the name is reserved in soft-delete. Either recover or purge first.

```bash
# List soft-deleted vaults
az keyvault list-deleted

# Recover soft-deleted vault
az keyvault recover --name MyVault

# Purge soft-deleted vault (permanently destroys all contents)
az keyvault purge --name MyVault
```

---

## RBAC vs. Access Policies — Internals

### Access Policy Model (Legacy)

Access policies are stored directly on the Key Vault resource in Azure Resource Manager. Each policy entry is a tuple of:
- Object ID (user, group, service principal, managed identity)
- Permissions for keys (list of operations)
- Permissions for secrets (list of operations)
- Permissions for certificates (list of operations)

**Limits**: Maximum 1024 access policy entries per vault. Exceeded in large organizations.

**No inheritance**: Access policies do not inherit from RBAC or management group policies. If a user has Contributor role on the subscription, they still cannot access secret values without an explicit access policy or RBAC role.

**Management vs. data plane split**: Azure RBAC controls the management plane (create/delete vault, view configuration). Access policies (or RBAC) control the data plane (read/write secrets).

### RBAC Data Plane Model (default for new vaults from API 2026-02-01)

When `--enable-rbac-authorization` is set to `true`:
- Access policies are completely ignored
- Azure RBAC roles control all data plane access
- Roles assigned at vault scope, resource group scope, or subscription scope
- Supports conditional access (based on tags, resource names, etc.)

**Data plane RBAC roles** are a separate set from management plane roles. A user with `Contributor` on the resource group can manage the vault configuration but cannot read secret values unless also assigned a data plane role.

**Scoping behavior**:
```
Subscription: Key Vault Secrets User → access to ALL vaults in subscription
  Resource Group: Key Vault Secrets User → access to ALL vaults in RG
    Vault: Key Vault Secrets User → access to THIS vault only (recommended)
      Secret / key / certificate: single object (exceptions only)
```

---

## BYOK (Bring Your Own Key)

Import your own key material into Key Vault or Managed HSM under HSM protection.

### Standard Import (Wrapped Key)

```
1. Generate target key in Key Vault / MHSM → get wrapping key (exchange key)
2. Locally generate your key in HSM / nCipher / Luna
3. Wrap your key with the exchange key using RSA-AES key wrapping
4. Upload the wrapped key to Key Vault
5. Key Vault / HSM unwraps and imports — your key never travels in plaintext
```

```bash
# Generate wrapping key in Key Vault
az keyvault key create --vault-name MyVaultPremium --name kek --kty RSA-HSM \
    --ops import --size 4096

# Get wrapping public key
az keyvault key download --vault-name MyVaultPremium --name kek --file kek.pem

# (External: wrap your key with kek.pem using BYOK tool)

# Import wrapped key
az keyvault key import --vault-name MyVaultPremium --name my-byok-key \
    --byok-file wrapped-key.byok
```

### Managed HSM Disaster Recovery

The security domain lets you recover into a new Managed HSM instance:

1. `az keyvault security-domain init-recovery` on the new HSM
2. `az keyvault security-domain upload` with the quorum of private keys
3. `az keyvault restore start` to restore a full backup taken with `az keyvault backup start`

---

## Geo-Redundancy and Availability

### Replication and Failover

- **Zones:** zone redundancy is on by default in regions with availability zones.
- **Paired region:** contents replicate asynchronously to the paired region when it is in the same geography. Not available in Brazil South, Brazil Southeast, West US 3, or unpaired regions.
- **Failover:** Microsoft-initiated only, best effort, possibly after hours. After failover the vault is **read-only**: list/get, encrypt/decrypt, wrap/unwrap, sign/verify, and backup work; writes and configuration changes do not. Recent writes can be lost.
- **Tighter objectives:** run separate vaults per region, copy with backup/restore, and fail over in the application.

Source: https://learn.microsoft.com/en-us/azure/reliability/reliability-key-vault

### Cross-Region Access Pattern

For latency-sensitive workloads requiring writes in multiple regions, create a vault in each region and use your application-layer logic to write to the appropriate vault:

```
Region A: vault-prod-eastus.vault.azure.net
Region B: vault-prod-westus.vault.azure.net
```

Use Azure Traffic Manager or Application Gateway with region affinity to route requests.

---

## Key Rotation

### Manual Rotation

```bash
# Create new key version (new rotation)
az keyvault key rotate --vault-name MyVault --name my-key

# List all versions
az keyvault key list-versions --vault-name MyVault --name my-key
```

### Automated Rotation Policy

Set an automatic rotation schedule (Portal or via REST/ARM):

```bash
# Set rotation policy (rotate 30 days before expiry)
az keyvault key rotation-policy update \
    --vault-name MyVault \
    --name my-key \
    --value '{
      "lifetimeActions": [
        {
          "trigger": {"timeBeforeExpiry": "P30D"},
          "action": {"type": "Rotate"}
        },
        {
          "trigger": {"timeBeforeExpiry": "P7D"},
          "action": {"type": "Notify"}
        }
      ],
      "attributes": {
        "expiryTime": "P1Y"
      }
    }'
```

### Key Rotation for Disk Encryption

Azure Disk Encryption (ADE) **retires September 15, 2028**: after that, ADE-encrypted disks fail to unlock on reboot. Use encryption at host for new VMs and migrate existing ones (https://learn.microsoft.com/en-us/azure/virtual-machines/disk-encryption-migrate).

For Server-Side Encryption (SSE) with customer-managed keys (CMK):
- Key rotation does NOT require re-encrypting disk data
- Envelope encryption: DEK is re-wrapped with new key version
- DEK unwrapping then uses the new key version
- Old key versions must be retained until all encrypted snapshots using that version are deleted

---

## Network Architecture

### Private Endpoint DNS Resolution

When using private endpoints, Key Vault DNS must resolve to the private IP:

```
vault.azure.net → Private DNS Zone: privatelink.vaultcore.azure.net
MyVault.vault.azure.net → A record: 10.0.1.5 (private endpoint IP)
```

For on-premises or hybrid access:
- Use DNS forwarder (Azure Private Resolver or custom DNS)
- Forward `privatelink.vaultcore.azure.net` queries to Azure DNS (168.63.129.16)

### Service Endpoints vs. Private Endpoints

| Feature | Service Endpoints | Private Endpoints |
|---|---|---|
| Traffic path | Through public internet backbone | Through private IP, no public internet |
| DNS | Public FQDN | Private DNS zone |
| Cost | No extra charge | PE + DNS zone charges |
| Exfiltration protection | No | Yes (traffic stays on private network) |
| Recommendation | Legacy; use private endpoints | Recommended for production |

---

## Throttling and Limits

Maximum transactions per 10 seconds, per vault per region (subscription-wide limit is five times the vault limit):

| Operation | HSM keys | Software keys |
|---|---|---|
| RSA 2048, EC (all curves) | 2,000 | 4,000 |
| RSA 3072 | 500 | 1,000 |
| RSA 4096 | 250 | 500 |
| oct-HSM | 2,000 | n/a |
| Key create / release | 10 | 20 |

| Operation | Limit |
|---|---|
| Secret create, certificate import, key import (combined) | 300 |
| All other secret and vault transactions | 4,000 |

Source: https://learn.microsoft.com/en-us/azure/key-vault/general/service-limits

**429 Too Many Requests**: Implement exponential backoff with jitter. SDK clients (Azure SDK) handle retry automatically with configurable policy.

**Strategies to avoid throttling**:
- Cache secrets locally (in-memory) with reasonable TTL
- Batch certificate operations
- Use Key Vault References for App Service (reduces per-request API calls)
- Multiple vaults for high-throughput workloads

---

## SLA and Compliance

| Tier | FIPS level |
|---|---|
| Standard | 140-2 Level 1 |
| Premium | 140-3 Level 3 for new HSM keys (Platform 2); 140-2 Level 2 for Platform 1 versions |
| Managed HSM | 140-3 Level 3 (all keys) |

Check the current Microsoft Service Level Agreement for availability commitments.

Compliance certifications: PCI DSS, HIPAA, FedRAMP, ISO 27001, SOC 1/2, HITRUST. Check Azure compliance documentation for current certifications — the set expands regularly.
