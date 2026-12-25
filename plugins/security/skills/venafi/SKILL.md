---
name: venafi
description: "Expert agent for Venafi / CyberArk Machine Identity Security. Covers Certificate Manager (formerly TLS Protect; self-hosted and SaaS/NGTS), Code Sign Manager, SSH Manager, certificate lifecycle management, machine identity policy, SPIFFE/SPIRE integration, and CyberArk and Palo Alto Networks naming. WHEN: \"Venafi\", \"TLS Protect\", \"CodeSign Protect\", \"machine identity\", \"Venafi Trust Protection Platform\", \"Venafi Cloud\", \"Venafi Firefly\", \"certificate discovery\", \"MSSP\", \"certificate policy enforcement\"."
license: MIT
---

# Venafi / CyberArk Machine Identity Security

This skill covers the Venafi machine identity products, which now sit under Palo Alto Networks: CyberArk acquired Venafi in October 2024, and Palo Alto Networks completed its acquisition of CyberArk on 2026-02-11.

## Current Names and Releases (as of December 2026)

| Former name | Current name |
|---|---|
| Venafi Trust Protection Platform (TPP) | Trust Protection Foundation (current docs: 26.2); hosts Certificate Manager - Self-Hosted |
| TLS Protect Cloud / Venafi as a Service | CyberArk Certificate Manager, SaaS; Palo Alto Networks now offers Next-Gen Trust Security (NGTS) as this SaaS line |
| CodeSign Protect | Code Sign Manager - Self-Hosted |
| SSH Protect | SSH Manager |
| Venafi Firefly | CyberArk Workload Identity Manager |
| CyberArk Vault | Idira Vault (Idira is Palo Alto Networks' brand for CyberArk identity products) |

- Users and old scripts still say "Venafi", "TPP" and "TLS Protect"; API paths, the `venafi` Terraform provider and the cert-manager `venafi` issuer keep those names.
- SaaS API-key access and NGTS service-account access (through Strata Cloud Manager) are different connection types in client tools. Confirm which one the tenant uses.
- Documentation is moving to Palo Alto Networks TechDocs and is temporarily split across sites.
- Certificate Manager - Self-Hosted 26.1 and later no longer accepts username/password API authentication; use OAuth access tokens.
- Publicly trusted TLS certificates are capped at 200 days, falling to 100 days on 2027-03-15 and 47 days on 2029-03-15; set policy-zone validity and renewal windows to match.
- Current open-source clients: VCert 5.15.0, Terraform provider `Venafi/venafi` 0.25.0 (2026-12-11).

## How to Approach Tasks

1. **Identify the product**: Certificate Manager (Self-Hosted, SaaS or NGTS), Code Sign Manager, SSH Manager, or Workload Identity Manager.
2. **Identify deployment model**: self-hosted (Trust Protection Foundation) or SaaS.
3. **Classify the request**: Discovery, policy, issuance, renewal, revocation, integration, or reporting.

## Product Portfolio

### Certificate Manager (formerly TLS Protect)

Certificate lifecycle management for TLS/X.509 certificates.

**Deployment options**:
- **Self-Hosted** (on Trust Protection Foundation): on-premises or IaaS; full control; suits regulated and isolated environments
- **SaaS / NGTS**: managed service; integrates with cloud-native tools

**Core capabilities**:
- **Discovery**: Continuously scan networks, cloud environments, code repositories for certificates
- **Inventory**: Single pane of glass for all certificates regardless of issuing CA
- **Policy**: Enforce key length, algorithm, validity period, issuing CA requirements
- **Automation**: Automate issuance, renewal, and provisioning to endpoints
- **Integration**: 300+ integrations (F5, A10, NetScaler, IIS, nginx, Apache, Kubernetes, Terraform, Ansible)

### Code Sign Manager (formerly CodeSign Protect)

Manage code signing certificate lifecycle:
- Control who can sign code and with which certificates
- Enforce signing policies (no personal certificates for production signing)
- Audit all signing events
- HSM integration for key protection
- Integrates with build pipelines (Jenkins, GitHub Actions, Azure DevOps)

### SSH Manager (formerly SSH Protect)

Manage SSH keys and certificates:
- Discover all SSH keys across infrastructure
- Identify unmanaged, orphaned, or overly permissive SSH keys
- Issue SSH certificates (short-lived via OpenSSH CA or step-ca integration)
- Enforce SSH access policies

### Workload Identity Manager (formerly Firefly)

Lightweight issuer for cloud-native and Kubernetes workloads:
- Issues short-lived certificates under policy managed centrally
- Supports SPIFFE-style workload identities
- `vcert enroll` supports it (VCert 5.1+)

---

## Self-Hosted (TPP) Architecture

```
Venafi TPP
├── Venafi Platform Server (web UI + API)
├── Trust Protection Platform Database (SQL Server)
├── Policy Engine (certificate policies, CA connectors)
├── Discovery Engine (network scanner)
├── Certificate Authority Connectors
│   ├── Microsoft AD CS
│   ├── DigiCert
│   ├── Entrust
│   ├── Let's Encrypt (ACME)
│   ├── HashiCorp Vault PKI
│   └── ... (many more)
└── Adaptable CA / Adaptable App drivers (extensible)
```

### Policy Zones

Policy zones define rules for certificate issuance. Applications request certificates from a policy zone, which enforces:

```
Policy Zone: "Production-TLS"
  Allowed Key Types: RSA 2048+, ECDSA P-256+
  Max Validity: 90 days
  Issuing CA: DigiCert OV
  Allowed Domains: *.example.com, *.api.example.com
  Require Manual Approval: No
  Subject Policy:
    Organization: Must be "Example Corp"
    Country: Must be "US"
```

### Venafi API

```bash
# Authenticate with an OAuth access token issued for an API Integration
# (request and grant: see VCert `getcred`)
vcert getcred -u https://tpp.example.com --username svc-venafi --password '<password>'

# Request a certificate
curl -X POST https://tpp.example.com/vedsdk/certificates/request \
    -H "Authorization: Bearer <access-token>" \
    -H "Content-Type: application/json" \
    -d '{
        "PolicyDN": "\\VED\\Policy\\Production-TLS",
        "Subject": "api.example.com",
        "SubjectAltNames": [{"Type": 2, "Name": "api.example.com"}],
        "KeyAlgorithm": "RSA",
        "KeyBitSize": 2048,
        "CADN": "\\VED\\Policy\\Administration\\CA-Templates\\DigiCert-OV"
    }'
# Returns: CertificateDN (DN of certificate object)

# Retrieve certificate (after issuance)
curl -X POST https://tpp.example.com/vedsdk/certificates/retrieve \
    -H "Authorization: Bearer <access-token>" \
    -H "Content-Type: application/json" \
    -d '{"CertificateDN":"\\VED\\Policy\\Production-TLS\\api.example.com","Format":"Base64","IncludeChain":true}'
```

### Venafi Kubernetes Integration

**cert-manager CyberArk (`venafi`) Issuer** (most common):
```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: venafi-tpp-issuer
spec:
  venafi:
    zone: "\\VED\\Policy\\Kubernetes-TLS"
    tpp:
      url: https://tpp.example.com/vedsdk
      credentialsRef:
        name: venafi-tpp-secret  # K8s Secret with access-token (username/password fails on 26.1+)
      caBundle: <base64-encoded-tpp-ca-cert>
```

### Terraform Provider

```hcl
provider "venafi" {
  url          = "https://tpp.example.com/vedsdk"
  access_token = var.venafi_access_token
  zone         = "\\VED\\Policy\\Production-TLS"
}

resource "venafi_certificate" "server_cert" {
  common_name  = "api.example.com"
  san_dns      = ["api.example.com", "api-v2.example.com"]
  algorithm    = "RSA"
  rsa_bits     = 2048
  key_password = var.key_password

  # Re-enroll when `terraform apply` runs within 360 hours (15 days) of expiry
  expiration_window = 360
}

output "certificate_pem" {
  value     = venafi_certificate.server_cert.certificate
  sensitive = false
}

output "private_key_pem" {
  value     = venafi_certificate.server_cert.private_key_pem
  sensitive = true
}
```

---

## Certificate Discovery

Venafi's Discovery engine finds certificates across:
- **Network scanning**: TCP port scanning with TLS handshake (443, 8443, any custom port)
- **Agent-based**: Deploy lightweight agent on servers
- **Bulk import**: Import CSV, PKCS12, PEM files
- **Cloud integrations**: AWS ACM, Azure Key Vault, GCP Certificate Manager, Kubernetes

### Setting Up Network Discovery

```
TPP UI → Installations → Certificate Manager → Discoveries → New Discovery
  Discovery Type: Network
  IP/CIDR range: 10.0.0.0/8
  Ports: 443, 8443, 8080
  Schedule: Daily at 02:00
  
Findings imported into:
  Tree Location: \VED\Policy\Discovery\Network
```

---

## SPIFFE Workload Identities

Use Workload Identity Manager for short-lived workload certificates under central policy. Confirm the supported SPIRE integration pattern (for example, as upstream authority) and the SVID types in current documentation before designing around it.

```
Spiffe ID example: spiffe://example.com/ns/production/sa/api-service
Recommended policy: 1h lifetime, ECDSA key, allowed ID prefix per namespace
```

---

## Reporting and Compliance

Venafi provides out-of-box reports:
- **Expiring Certificates**: Certificates expiring within N days
- **Weak Certificates**: RSA < 2048, SHA-1, MD5
- **Non-compliant Certificates**: Outside policy zone rules
- **Unmanaged Certificates**: Discovered but not managed by Venafi
- **CA Usage Report**: Which CAs are issuing how many certificates

### Dashboard KPIs

- Total managed certificates
- % of certificates with automation enabled
- Certificates expiring in 30/60/90 days
- Discovery coverage (% of network scanned)
- Policy compliance rate

---

## Common Operational Tasks

### Renewing a Certificate

**Automated renewal** (preferred): Configure automatic renewal in the application driver (IIS, nginx, F5). Venafi handles renewal when threshold is reached.

**Manual renewal via API**:
```bash
curl -X POST https://tpp.example.com/vedsdk/certificates/renew \
    -H "Authorization: Bearer <access-token>" \
    -H "Content-Type: application/json" \
    -d '{"CertificateDN":"\\VED\\Policy\\Production-TLS\\api.example.com"}'
```

### Revoking a Certificate

```bash
curl -X POST https://tpp.example.com/vedsdk/certificates/revoke \
    -H "Authorization: Bearer <access-token>" \
    -H "Content-Type: application/json" \
    -d '{
        "CertificateDN": "\\VED\\Policy\\Production-TLS\\api.example.com",
        "Reason": 4,
        "Comments": "Replaced by new certificate",
        "Disable": false
    }'
# Reason 4 = superseded. Disable false = revoke only, true = revoke and disable
```

### Bulk Operations

Venafi supports bulk operations via API:
- Bulk renew: All certs expiring within X days in a policy zone
- Bulk revoke: All certs for a specific CA (e.g., after CA compromise)
- Bulk move: Move certificates between policy zones after re-org

## Official Vendor Sources
Cite and fetch only these domains for Venafi; anything else needs owner vetting.
- Vendor: Palo Alto Networks / CyberArk (Venafi)
- Domains: `docs.venafi.com`, `venafi.com`, `docs.cyberark.com`, `cyberark.com`, `paloaltonetworks.com`, `docs.paloaltonetworks.com`, `github.com/Venafi`
- Key pages: https://www.paloaltonetworks.com/network-security/next-gen-trust-security/certificate-manager, https://docs.venafi.com/Docs/current/TopNav/Content/Release-Documents/Readme.php, https://docs.venafi.com/Docs/current/TopNav/Content/EncryptionKeys/c-encryptionKeys-SystemKeys-Overview.php, https://www.cyberark.com/press/venafi-unveils-new-product-capabilities-to-help-organizations-prepare-for-a-multi-cloud-and-post-quantum-future/

## Post-Quantum Cryptography (PQC)

As of December 2026, the products formerly called TLS Protect and CodeSign Protect support ML-DSA and SLH-DSA (announced 2024-10-02); actual PQC certificates also depend on the downstream CA, and endpoint TLS key exchange is set on each endpoint, not by Venafi.

- Always use discovery and algorithm reports to inventory quantum-vulnerable certificates; that inventory is the migration plan.
- Always report which certificates chain to an ECDSA P-256 CA key and restrict policy zones' issuing CAs accordingly: Chrome intends to stop trusting P-256 CA keys from 2027-03-15 (Google: https://blog.google/security/keeping-https-connections-safe-in-chrome/, fetched 2026-12-05). For private CAs, whether the change covers privately installed roots is [UNVERIFIED]; prefer P-384/RSA CA keys for new hierarchies.
- Always confine ML-DSA to pilot policy folders backed by a PQC-capable CA; keep public-TLS policy classical.
- Always enforce short maximum validity and automated provisioning so algorithm changes roll out with renewal.

Read `references/pqc-security.md` for the exposure inventory, policy patterns, vcert verification, and gaps. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.
