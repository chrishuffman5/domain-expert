---
name: pki
description: "Routing agent for PKI and Certificate Lifecycle Management. Delegates to Let's Encrypt, Venafi, DigiCert, cert-manager, EJBCA, and smallstep specialists. Handles PKI design, CA hierarchy, X.509 concepts, ACME protocol, and certificate automation strategy. WHEN: \"PKI\", \"certificate authority\", \"CA hierarchy\", \"TLS certificate\", \"certificate lifecycle\", \"ACME\", \"X.509\", \"certificate rotation\", \"certificate renewal\", \"CLM\", \"machine identity\". Do NOT use for vendor-specific questions -- use the `lets-encrypt`, `venafi`, `digicert`, `cert-manager`, `ejbca`, or `smallstep` skill."
license: MIT
---

# PKI & Certificate Lifecycle Management

This skill covers PKI and Certificate Management. It classifies requests, points to technology-specific sibling skills, and answers cross-cutting questions about certificate strategy, CA design, and lifecycle management.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Tool-specific** — Read the matching sibling skill
   - **CA hierarchy design** — Answer here with `references/concepts.md`
   - **Certificate strategy** — Answer here (public vs. private CA, short-lived vs. long-lived)
   - **ACME protocol** — Load `references/concepts.md`
   - **Compliance/regulatory** — Answer here with CA requirements by framework
   - **Migration** — Identify source and target, read both sibling skills

2. **Load context** — For foundational questions, read `references/concepts.md`

3. **Identify technology** — See routing table below

## Technology Routing Table

| If the request involves... | Delegate to |
|---|---|
| Let's Encrypt, ACME automation, certbot, acme.sh | `lets-encrypt` |
| Venafi, now CyberArk Certificate Manager (formerly TLS Protect), Code Sign Manager, Next-Gen Trust Security | `venafi` |
| DigiCert, CertCentral, Trust Lifecycle Manager, DigiCert ONE | `digicert` |
| cert-manager, Kubernetes certificates, Issuers, ClusterIssuers | `cert-manager` |
| EJBCA, Keyfactor, enterprise CA, ACME/EST/SCEP/CMP protocols | `ejbca` |
| smallstep, step-ca, step CLI, internal PKI, SSH certificates | `smallstep` |

## Public TLS Limits (as of December 2026)

| Certificates issued from | Maximum validity |
|---|---|
| 2026-03-15 | 200 days (current) |
| 2027-03-15 | 100 days |
| 2029-03-15 | 47 days |

Source: CA/Browser Forum Ballot SC-081v3, https://cabforum.org/2025/04/11/ballot-sc081v3-introduce-schedule-of-reducing-validity-and-data-reuse-periods/. The ballot also shortens domain-validation reuse. CAs may issue shorter than the maximum (Let's Encrypt: 90 days now, 64 from 2027-02-10, 45 from 2028-02-16). Public CAs are also removing the client authentication EKU from TLS certificates, so issue mTLS client certificates from a private CA.

## Certificate Strategy

### When to Use a Public CA

Use a publicly-trusted CA (Let's Encrypt, DigiCert, etc.) for:
- Any certificate that must be trusted by browsers, mobile devices, or external clients
- Customer-facing APIs and web applications
- External integrations where you cannot control the trust store

### When to Use a Private/Internal CA

Use a private CA (Vault PKI, EJBCA, smallstep, internal AD CS) for:
- Internal service-to-service TLS
- mTLS client certificates
- Developer/staging environments
- Short-lived certificates for CI/CD
- SSH host certificates and user certificates

### Short-Lived vs. Long-Lived Certificates

| Dimension | Longer-Lived (months to years) | Short-Lived (hours to days) |
|---|---|---|
| Revocation needed? | Yes (CRL/OCSP required) | No (expiry is revocation) |
| Automation required? | Recommended | Mandatory |
| Risk on key compromise | High (valid until expiry) | Low (expires soon anyway) |
| Operational complexity | Lower (less frequent renewal) | Higher (constant renewal) |
| Industry direction | Declining (public maximum falls to 47 days) | Growing (Let's Encrypt offers 160-hour certificates) |

Let's Encrypt's 6-day (160-hour) `shortlived` profile and IP address certificates are generally available since January 2026. See `lets-encrypt`.

### CA Hierarchy Design

#### Public-Facing Services

```
External Root CA (DigiCert, Let's Encrypt, etc.)
  └── Their Intermediate CA (managed by CA)
        └── Your TLS certificates (within the current maximum, automated)
```

Use ACME for automation. No intermediate CA management needed.

#### Internal Services

```
Offline Root CA (self-generated, air-gapped)
  └── Online Intermediate CA (Vault PKI, EJBCA, step-ca)
        ├── TLS server certificates (24-72h for mTLS, 30-90d for internal TLS)
        ├── mTLS client certificates (short-lived)
        └── SSH host/user certificates (short-lived)
```

Keep the Root CA offline. If the online intermediate is compromised, revoke the intermediate cert from the root (offline), re-issue a new intermediate.

#### Enterprise / Regulated

```
Internal Root CA (HSM-backed, air-gapped)
  ├── Issuing CA for Infrastructure (Vault PKI / EJBCA / AD CS)
  │     ├── Server TLS
  │     └── mTLS client certs
  ├── Issuing CA for Code Signing (air-gapped)
  │     └── Code signing certificates
  └── Issuing CA for Email (S/MIME)
        └── User email certificates
```

## Certificate Automation Approaches

### ACME (Automated Certificate Management Environment)

ACME (RFC 8555) is the standard for automated certificate issuance and renewal. Supported by:
- Let's Encrypt (free, public)
- ZeroSSL (free, public)
- Google Trust Services (free, public)
- Vault PKI engine (internal)
- EJBCA (internal)
- step-ca (internal)
- DigiCert, Sectigo (paid, ACME support)

ACME clients:
- **certbot** — The reference implementation, widely supported
- **acme.sh** — Bash-based, lightweight, broad DNS provider support
- **cert-manager** — Kubernetes-native, integrates with ACME
- **Caddy** — Built-in ACME, automatic HTTPS
- **Traefik** — Built-in ACME
- **step CLI** — CLI with built-in ACME client

### cert-manager (Kubernetes)

The standard for certificate management in Kubernetes. Supports multiple issuers:
- ACME (Let's Encrypt, ZeroSSL)
- Vault PKI
- CyberArk Certificate Manager (the `venafi` issuer)
- AWS Private CA (external issuer)
- Self-signed
- Custom CA

See `cert-manager` for complete guidance.

### CyberArk Certificate Manager (Venafi) / DigiCert TLM (Enterprise CLM)

For large enterprises requiring:
- Visibility across all certificates (discovery)
- Policy enforcement (no weak keys, expiry limits)
- Workflow approvals
- Multi-CA support
- Compliance reporting

## Certificate Discovery and Inventory

Before automating, discover your existing certificate estate:

**Methods**:
- **CT log scanning**: `crt.sh`, Censys Platform, Shodan for internet-facing certs
- **Network scanning**: Nmap/Masscan with TLS negotiation, Qualys SSL Labs
- **Active Directory**: AD CS enrollment records
- **CyberArk Certificate Manager / DigiCert Trust Lifecycle Manager**: Continuous discovery

**Why it matters**: Organizations typically have 2-5x more certificates than they track. Undiscovered expiring certs cause outages.

## Compliance Requirements

### PCI-DSS

- Minimum TLS 1.2 for cardholder data transmission
- 2048-bit RSA or 256-bit EC minimum
- Certificate expiry monitoring required
- No expired or self-signed certs for external services

### FIPS 140-3

- RSA 2048/3072/4096 with SHA-2
- ECDSA P-256/P-384/P-521
- No MD5, SHA-1, or RSA-1024

### CA/Browser Forum (Public CAs)

- Maximum validity follows the SC-081v3 schedule above (200 days now)
- SAN required (CN deprecated for hostname)
- CAA DNS records checked at issuance
- CT log submission required
- OCSP is optional for CAs; do not assume a responder exists (Let's Encrypt has shut its OCSP service off)

### US Federal / FedRAMP

- FIPS 140-3 Level 1+ for software, Level 3 for HSM
- Common Access Card (CAC) / PIV compliance for user certs
- Certificate Policy (CP) and Certification Practice Statement (CPS) required
- Federal PKI bridge cross-certification for some use cases

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, ML-DSA (RFC 9881), SLH-DSA (RFC 9909), ML-KEM (RFC 9935) and composite ML-DSA (RFC 10073) X.509 profiles are published, private CAs (AD CS on Windows Server 2025, EJBCA 9.1+, DigiCert Private CA/TLM, Venafi) can issue ML-DSA certificates, but the CA/Browser Forum TLS Baseline Requirements permit no PQC algorithm for public TLS certificates.

- Always fix key exchange first: enable hybrid X25519MLKEM768 on TLS terminators. Harvest-now-decrypt-later targets the handshake, not the certificate.
- Always migrate signatures root-first by building a parallel PQC hierarchy; a PQC leaf under an RSA/ECDSA root gives no quantum protection, and AD CS cannot migrate a CA in place.
- Never issue new long-lived (15+ year) classical roots; NIST IR 8547 deprecates RSA/ECDSA after 2030 and disallows them after 2035.
- Always automate renewal and shorten lifetimes now; with 47-day public certs by 2029 the algorithm swap becomes a renewal, not a project.
- Never deploy stateful LMS/XMSS keys outside an HSM that enforces one-time state; never use FALCON in production.
- Always inventory every TLS chain you serve for ECDSA P-256 (secp256r1) CA keys and replace affected certificates before 2027-03-15: Chrome intends to stop trusting P-256 CA keys then (full-page interstitial). Google advises a CA without a P-256 key (ideally CNSA 1.0-compliant), moving server keys off P-256, and hybrid X25519MLKEM768. Scope for enterprise-installed private roots is [UNVERIFIED].

Read `references/pqc-security.md` for standards status (FIPS 203/204/205, SP 800-208, LAMPS RFCs, CA/B Forum), pure vs composite vs dual-chain strategy, migration order, verification commands, and CBOM inventory. Vendor specifics live in each CA/CLM skill's PQC section.

Source for the Chrome P-256 CA deadline: https://blog.google/security/keeping-https-connections-safe-in-chrome/ (fetched 2026-12-05).

## Reference Files

- `references/pqc-security.md` — PQC migration for PKI: standards, LAMPS RFCs, CA/B Forum position, hierarchy strategy, migration order, verification.
- `references/concepts.md` — PKI fundamentals: X.509 certificate structure, certificate chains, CRL/OCSP, CT logs, ACME protocol detail, challenge types, rate limits. Load for foundational questions.
