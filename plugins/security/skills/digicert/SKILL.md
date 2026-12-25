---
name: digicert
description: "Expert agent for DigiCert CertCentral and Trust Lifecycle Manager. Covers OV/EV/DV certificate ordering, auto-renewal, DigiCert ONE platform, Trust Lifecycle Manager (vendor-agnostic CLM), CT log monitoring, ACME support, and API automation. WHEN: \"DigiCert\", \"CertCentral\", \"Trust Lifecycle Manager\", \"DigiCert ONE\", \"DigiCert ACME\", \"OV certificate\", \"EV certificate\", \"code signing\", \"DigiCert API\", \"certificate discovery DigiCert\"."
license: MIT
---

# DigiCert

This skill covers DigiCert's certificate management platform. It has deep knowledge of CertCentral, Trust Lifecycle Manager (TLM), DigiCert ONE, certificate types, validation processes, and automation.

## Current State (as of December 2026)

- **Public TLS validity**: DigiCert caps certificates at 199 days (since 2026-02-24; CA/Browser Forum limit 200). The CA/Browser Forum limit falls to 100 days on 2027-03-15 (DigiCert: 99) and 47 days on 2029-03-15 (DigiCert: 46). Multi-year plans cover up to three years of reissues, not one long certificate.
- **New default hierarchy**: since 2026-11-12, browser-trusted TLS issues by default from DigiCert TLS RSA4096 Root G5 / TLS ECC P384 Root G5. Global G2/G3 can still be selected, but G2/G3 issuance leaves CertCentral on 2027-06-08 (exceptions until 2027-09-14) and Chrome stops trusting certificates from G2/G3 on 2027-09-15. Never pin roots or intermediates.
- **Client authentication EKU**: off by default in public TLS since 2025-10-01; removed entirely, including reissues, on 2027-03-01. Move mTLS client certificates to a private PKI (or X9 PKI).
- **Code signing**: maximum validity 459 days since 2026-02-24.
- **CertCentral Discovery and Managed Automation** retired on 2026-10-01 for Enterprise and Partner accounts; use Trust Lifecycle Manager.
- **Domain validation**: DigiCert began retiring the "Email to DNS TXT/CAA contact" methods on 2026-12-17. Prefer DNS or HTTP-based validation.

## How to Approach Tasks

1. **Identify the platform**: CertCentral (standard cert ordering/management) vs. Trust Lifecycle Manager (enterprise CLM, vendor-agnostic).
2. **Identify certificate type**: DV (domain validation), OV (organization validation), EV (extended validation), code signing, client certificate, S/MIME.
3. **Classify the request**: Ordering, renewal, automation, discovery, compliance, or API integration.

## DigiCert Product Overview

### CertCentral

DigiCert's primary portal for ordering and managing publicly-trusted certificates:
- DV, OV, EV TLS certificates (single-domain, multi-SAN, wildcard)
- Code signing certificates (OV, EV)
- Document signing (DocuSign integration)
- Client certificates (personal authentication)
- Unified Communications (UCC) / SAN certificates for Exchange

### Trust Lifecycle Manager (TLM)

Enterprise-grade CLM (Certificate Lifecycle Management) platform:
- **Vendor-agnostic**: Manage certificates from DigiCert AND other CAs (Let's Encrypt, Entrust, Sectigo, internal AD CS)
- Discovery across network, cloud, and code repositories
- Policy enforcement
- Automation workflows
- Reporting and compliance dashboards
- Takes over the discovery and managed automation that CertCentral offered

### DigiCert ONE

Unified platform umbrella containing:
- Trust Lifecycle Manager
- Private CA
- Software Trust Manager (code signing)
- Device Trust (device certificates)
- Document Trust

---

## Certificate Types

### TLS/SSL Certificates

| Type | Validation Level | Validation Time | SAN/Wildcard | Use Case |
|---|---|---|---|---|
| DV SSL | Domain only (email/DNS/file) | Minutes | Multi-SAN, wildcard OK | Internal tools, personal sites |
| OV SSL | Domain + org verification | 1-3 days | Multi-SAN, wildcard OK | Business websites, APIs |
| EV SSL | Domain + org + extended vetting | 3-7 days | Multi-SAN only (no wildcard) | Banking, e-commerce |
| Wildcard OV | Domain + org | 1-3 days | Wildcard only | Subdomains |

**EV certificate limitations**: EV certificates cannot be wildcards (CA/Browser Forum rule). Each SAN must be individually validated.

**Current CA/Browser Forum rules**:
- Maximum validity: 200 days (DigiCert issues 199); 100 days from 2027-03-15
- CN deprecated; use SAN
- SHA-256 minimum
- 2048-bit RSA or P-256 ECDSA minimum

### Code Signing Certificates

| Type | Use Case | HSM Required? |
|---|---|---|
| OV Code Signing | Standard software signing | Yes (hardware token or HSM) |
| EV Code Signing | Extended vetting; needed for some Windows driver signing programs | Yes (hardware token or HSM) |
| DigiCert KeyLocker | Cloud key storage for code signing | Yes (DigiCert-managed HSM) |

Since June 2023 the CA/Browser Forum requires hardware-protected keys for both OV and EV code signing. EV no longer grants immediate Microsoft SmartScreen reputation: since 2024 reputation accumulates over time for OV and EV alike (https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/distribution-feature-status).

---

## CertCentral API

### Authentication

```bash
# API Key authentication
curl -X GET https://www.digicert.com/services/v2/user/me \
    -H "X-DC-DEVKEY: <your-api-key>" \
    -H "Content-Type: application/json"
```

### Order a Certificate

```bash
# Order an OV Multi-SAN certificate
curl -X POST https://www.digicert.com/services/v2/order/certificate/ssl_multi_domain \
    -H "X-DC-DEVKEY: <api-key>" \
    -H "Content-Type: application/json" \
    -d '{
        "certificate": {
            "common_name": "example.com",
            "dns_names": ["www.example.com", "api.example.com"],
            "csr": "<base64-encoded-CSR>",
            "signature_hash": "sha256"
        },
        "organization": {"id": 12345},
        "validity_years": 1,
        "payment_method": "balance",
        "auto_renew": 30
    }'
# Certificate lifetime is capped at 199 days regardless of the order term.
```

### Automation: ACME with DigiCert

DigiCert supports ACME with External Account Binding. Copy the directory URL and EAB key from the ACME credential you create; the URL depends on product and region (current credentials use a DigiCert ONE base such as `https://one.digicert.com/mpki/api/v1/acme/v2/directory`, with regional hosts for EU, US and Japan).

```bash
certbot certonly \
    --server <ACME-directory-URL-from-your-credential> \
    --eab-kid <eab-kid> \
    --eab-hmac-key <eab-hmac-key> \
    --email admin@example.com \
    --agree-tos \
    --standalone \
    -d example.com
```

```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: digicert-acme
spec:
  acme:
    server: <ACME-directory-URL-from-your-credential>
    email: admin@example.com
    privateKeySecretRef:
      name: digicert-acme-account-key
    externalAccountBinding:
      keyID: <eab-kid>
      keySecretRef:
        name: digicert-eab-hmac
        key: secret
    solvers:
    - http01:
        ingress:
          ingressClassName: <your-ingress-class>
```

---

## Trust Lifecycle Manager (TLM)

### Key Capabilities

**Certificate Discovery**:
- Network scanner: CIDR range scans with TLS handshake
- Cloud native: AWS ACM, Azure Key Vault, GCP Certificate Manager
- Kubernetes: cert-manager integration, namespace scanning
- Agent-based: Windows/Linux agents for local certificate stores

**Policy Enforcement**:
```
Policy examples:
  - No SHA-1 or MD5 signatures
  - RSA key >= 2048 bits, ECDSA >= P-256
  - Maximum validity: 199 days for public TLS (99 from 2027-03-15)
  - Issuing CA must be in approved list
  - Subject must include Organization (OV minimum)
  - Alert threshold: 60 days before expiry
  - Block threshold: 30 days before expiry (require renewal)
```

**Automation Workflows**:
- Trigger: Certificate expiry approaching
- Action: Request renewal from same or different CA
- Deliver: Deploy to endpoint (F5, A10, IIS, nginx, Kubernetes)
- Notify: Slack/Teams/email on success or failure

### TLM API

TLM uses the DigiCert ONE API framework:

```bash
# Base URL
https://one.digicert.com

# Authentication: API key in header
X-ONE-DEVKEY: <api-key>

# List certificates
GET /mpki/api/v1/certificate?status=Active&expiring_in_days=90

# Issue a certificate
POST /mpki/api/v1/certificate
{
  "profile": {"id": "<profile-id>"},
  "seat": {"seat_id": "<seat-id>"},
  "enrollment_source": "API",
  "csr": "<PEM-encoded-CSR>",
  "validity": {"days": 397}
}
# 397 days suits a private CA profile only; public TLS is capped at 199
```

---

## CT Log Monitoring

DigiCert offers CT log monitoring for domains you own (confirm which console provides it for your account):

1. **Verify domain ownership**
2. **Enable CT monitoring** for the verified domain
3. **Receive alerts** when any CA issues a certificate for your domain

Manual monitoring via crt.sh:
```bash
# Find all certificates for a domain
curl "https://crt.sh/?q=example.com&output=json" | jq '.[] | {cn: .common_name, issuer: .issuer_name, not_after: .not_after}'

# Find certificates with specific SAN
curl "https://crt.sh/?q=%.example.com&output=json"
```

### Setting Up CAA to Restrict Issuance to DigiCert

```dns
example.com. IN CAA 0 issue "digicert.com"
example.com. IN CAA 0 issuewild "digicert.com"
example.com. IN CAA 0 iodef "mailto:security@example.com"
```

---

## Best Practices

### Certificate Ordering

1. **Use SANs, not separate certificates**: Multi-SAN certificates reduce cost and management overhead
2. **Match validation level to use case**: DV for internal/dev, OV for production APIs, EV for payment pages
3. **Set auto-renewal**: Enable `auto_renew` in API orders (renew X days before expiry)
4. **Use 2048-bit RSA or P-256 ECDSA**: No benefit to 4096-bit for most use cases; just slower. Caveat: Google advises moving server keys off ECDSA P-256 and Chrome intends to distrust P-256 CA keys from 2027-03-15 (see PQC section).

### Certificate Lifecycle

1. **ACME where possible**: Automate issuance and renewal; eliminate manual processes
2. **Store private keys in HSM or secrets manager**: Never commit to VCS
3. **Inventory ALL certificates**: Use TLM discovery to find shadow IT certificates
4. **Monitor expiry independently**: Don't rely solely on CA renewal notifications
5. **Alert at 60 days, escalate at 30 days**: Provides time for approval workflows and deployment

### Code Signing

1. **Keep one signing identity**: SmartScreen publisher reputation builds over time; EV gives no instant bypass
2. **Hardware token or DigiCert KeyLocker**: Required by CA/B Forum since June 2023
3. **Limit signing to CI/CD pipeline**: Never allow developers to sign with production keys locally
4. **Timestamp all signatures**: Timestamps extend validity beyond certificate expiry for already-signed code

## Official Vendor Sources
Cite and fetch only these domains for DigiCert; anything else needs owner vetting.
- Vendor: DigiCert (Chrome trust-policy claims: Google, `blog.google`)
- Domains: `learn.microsoft.com` (SmartScreen behavior only), `digicert.com`, `docs.digicert.com`, `dev.digicert.com`, `knowledge.digicert.com`
- Key pages: https://docs.digicert.com/en/platform-overview/digicert-solutions-for-post-quantum-computing.html , https://docs.digicert.com/en/trust-lifecycle-manager/post-quantum-cryptography-pqc.html , https://docs.digicert.com/en/digicert-private-ca/set-up-a-private-ca/set-up-hsms-and-keypools/key-management.html , https://www.digicert.com/legal-repository/security , https://docs.digicert.com/en/whats-new/change-log/certcentral-change-log.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, DigiCert issues private ML-DSA, SLH-DSA, and ML-KEM certificates (Private CA; TLM/Device Trust/Software Trust Manager support ML-DSA and SLH-DSA), offers Quantum Central for discovery, and does not issue publicly trusted PQC certificates from CertCentral.

- Always run discovery (TLM or Quantum Central) first to inventory quantum-vulnerable certificates and endpoints.
- Always pilot ML-DSA in Private CA/TLM for internal mTLS and devices; keep CertCentral public TLS on ECDSA plus hybrid ML-KEM key exchange.
- Never plan on SLH-DSA outside U.S. data centers; it needs DigiCert's U.S.-only PQC HSM.
- Always check which issuing CA (intermediate and root) and CA key type each public TLS certificate chains to: Chrome intends to stop trusting ECDSA P-256 CA keys from 2027-03-15 (Google: https://blog.google/security/keeping-https-connections-safe-in-chrome/, fetched 2026-12-05). Reissue affected certificates under a non-P-256 hierarchy before then.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the per-product algorithm matrix, TLM/TrustEdge workflows, and verification.
