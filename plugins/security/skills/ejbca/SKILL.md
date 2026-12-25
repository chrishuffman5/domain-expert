---
name: ejbca
description: "Expert agent for Keyfactor EJBCA enterprise PKI platform. Covers CA hierarchy setup, ACME/EST/CMP/SCEP/OCSP protocols, Registration Authority (RA), HSM integration, Common Criteria, Kubernetes deployment, and REST/WS APIs. WHEN: \"EJBCA\", \"Keyfactor EJBCA\", \"enterprise PKI\", \"EJBCA ACME\", \"EJBCA EST\", \"EJBCA CMP\", \"EJBCA SCEP\", \"registration authority\", \"EJBCA Kubernetes\", \"Common Criteria PKI\"."
license: MIT
---

# Keyfactor EJBCA

This skill covers EJBCA (formerly PrimeKey, now Keyfactor EJBCA), the open-source and enterprise PKI platform. It has deep knowledge of EJBCA architecture, CA management, enrollment protocols, HSM integration, and enterprise deployments.

## Current Releases (as of December 2026)

- **EJBCA Enterprise**: 9.9 (December 2026) is the newest release; 9.8.3 also shipped in December 2026. EJBCA 9.4 and 9.5 are supported until May 2027, and 9.3 support ends December 2026. Check https://docs.keyfactor.com/ejbca/latest/supported-versions before planning.
- **EJBCA Community**: 9.6.3 is the latest tag of `Keyfactor/ejbca-ce`. Community trails Enterprise, lacks some features, and Keyfactor states it is not intended for production use.

## How to Approach Tasks

1. **Identify edition**: Community (LGPL, free), Enterprise (commercial), or EJBCA Cloud. (Keyfactor Command is a separate certificate lifecycle product.)
2. **Classify the request**: CA setup, enrollment protocol, RA configuration, protocol integration, HSM, or Kubernetes deployment.
3. **Identify enrollment protocol**: ACME, EST, CMP, SCEP, REST, WS (Web Services), or EJBCA RA UI.

## EJBCA Overview

EJBCA is a full-featured, open-source (Java EE) PKI platform with:
- **Common Criteria certification** for Enterprise releases (verify the certified version and assurance level)
- **Multiple enrollment protocols**: ACME, EST, CMP, SCEP, REST, Web Services
- **Multi-CA**: Run hundreds of CAs in a single instance
- **HSM integration**: PKCS#11 (Thales, nCipher, Utimaco, AWS CloudHSM, etc.)
- **RA (Registration Authority)**: Delegate enrollment without giving CA access
- **Role-based administration**: Granular access control
- **High availability**: Clustered, database-backed

---

## Architecture

```
EJBCA Cluster
├── CA Service (cryptographic operations)
│   ├── Root CA (offline recommended)
│   ├── Intermediate/Issuing CA (online)
│   └── OCSP Responder CA
│
├── VA (Validation Authority) — OCSP/CRL publishing
│
├── RA (Registration Authority) — enrollment front-end
│   ├── ACME protocol endpoint
│   ├── EST protocol endpoint
│   ├── CMP protocol endpoint
│   ├── SCEP protocol endpoint
│   └── REST API endpoint
│
├── Database (PostgreSQL, MySQL, MariaDB)
└── HSM (PKCS#11, optional but recommended for production)
```

---

## CA Hierarchy Setup

### Creating a Root CA

```
EJBCA Admin UI → CA Functions → Create new CA

Name: Root CA 2025
Subject DN: CN=Root CA 2025,O=Example Corp,C=US
CA Type: X509
Certificate Profile: RootCA
Validity: 30 years
Key Algorithm: RSA 4096 (or P-384 EC)
Signing Algorithm: SHA256WithRSA (or SHA384WithECDSA)
PKCS#11 HSM: select HSM token and key alias

For offline Root CA:
  Status: Initial (active for signing, but keep offline)
  Sign with: Self-signed
```

### Creating an Intermediate CA

```
EJBCA Admin UI → CA Functions → Create new CA

Name: Issuing CA 2025
Subject DN: CN=Issuing CA 2025,O=Example Corp,C=US
CA Type: X509
Certificate Profile: SubCA
Validity: 10 years
Signed by: Root CA 2025

For online operation:
  Status: Active
  CRL Generation: Enabled (24h period)
  OCSP: Enabled
  CRL Distribution Points: http://ejbca.example.com/ejbca/publicweb/webdist/certdist?cmd=crl&issuer=CN%3DIssuing+CA+2025...
  AIA: http://ejbca.example.com/ejbca/publicweb/webdist/certdist?cmd=cacert&issuer=...
```

---

## Certificate Profiles and End Entity Profiles

### Certificate Profile

Defines the X.509 fields and constraints for issued certificates:

```
Certificate Profile: TLS-Server-90Day
  Key Usage:
    Digital Signature: checked
    Key Encipherment: checked (RSA) / unchecked (ECDSA)
  Extended Key Usage:
    Server Authentication: checked
    Client Authentication: unchecked
  Basic Constraints:
    Critical: checked
    Is CA: NO
  Subject Alternative Names:
    DNS Name: allowed
    IP Address: allowed
  Validity:
    Certificate Validity: 90 days
    Allow Validity Override: No
  Signature Algorithm: SHA256WithRSA or SHA256WithECDSA
  OCSP No Check: unchecked
  CT Logging: enabled (for public CAs)
```

### End Entity Profile

Defines what information must be provided when enrolling:

```
End Entity Profile: Web-Service-Enrollment
  Subject DN Fields:
    Common Name: required
    Organization: required, default value: "Example Corp"
    Country: required, default value: "US"
  Subject Alternative Names:
    DNS Name: required
    IP Address: optional
  Certificate Profile: TLS-Server-90Day
  Default CA: Issuing CA 2025
  Available CAs: [Issuing CA 2025]
```

---

## Enrollment Protocols

### ACME (RFC 8555)

```bash
# EJBCA ACME directory URL
https://ejbca.example.com/ejbca/acme/directory

# certbot with EJBCA
certbot certonly \
    --server https://ejbca.example.com/ejbca/acme/directory \
    --email admin@example.com \
    --agree-tos \
    --standalone \
    -d myservice.example.com

# cert-manager ClusterIssuer with EJBCA ACME
```

```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: ejbca-acme
spec:
  acme:
    server: https://ejbca.example.com/ejbca/acme/directory
    email: admin@example.com
    privateKeySecretRef:
      name: ejbca-acme-account-key
    solvers:
    - http01:
        ingress:
          ingressClassName: <your-ingress-class>
```

**EJBCA ACME configuration**:
```
EJBCA Admin → RA Functions → ACME Configuration
  Alias: default
  End Entity Profile: Web-Service-Enrollment
  Certificate Profile: TLS-Server-90Day
  Pre-Authorization: HTTP-01, DNS-01
  Require Pre-Authorization: Yes
```

### EST (RFC 7030)

EST (Enrollment over Secure Transport) is a TLS-based certificate enrollment protocol, commonly used for IoT and network devices:

```
Endpoints:
  /cacerts         — Get CA certificates
  /simpleenroll    — Enroll (PKCS#10 CSR → certificate)
  /simplereenroll  — Re-enroll (renew existing certificate)
  /fullcmc         — Full CMC request
  
Authentication:
  Certificate-based (mTLS)
  Username/password (HTTP Basic over TLS)
  SRP (Secure Remote Password)
```

```bash
# EST enrollment with openssl
# 1. Generate key and CSR
openssl req -newkey rsa:2048 -nodes -keyout device.key \
    -subj "/CN=device-001/O=Example Corp" -out device.csr

# 2. EST simpleenroll (body is base64 DER)
openssl req -in device.csr -outform DER | base64 > device.b64
curl -X POST https://ejbca.example.com/.well-known/est/simpleenroll \
    -H "Content-Type: application/pkcs10" \
    -H "Content-Transfer-Encoding: base64" \
    --data-binary @device.b64 \
    --user enrolluser:password \
    --cacert ca-chain.pem \
    -o device.p7

# 3. Convert base64 PKCS#7 to PEM
base64 -d device.p7 | openssl pkcs7 -inform DER -print_certs -out device.crt
```

### CMP (RFC 4210 / RFC 4211)

CMP is used by network devices (routers, switches, PKI clients for automated renewal):

```bash
# CMP enrollment via OpenSSL
openssl cmp -cmd ir \
    -server ejbca.example.com:443 -tls_used \
    -path ejbca/publicweb/cmp/alias \
    -ref myref \
    -secret pass:password \
    -newkey device.key \
    -subject "/CN=device-001/O=Example Corp" \
    -certout device.crt
```

### SCEP (Simple Certificate Enrollment Protocol)

Commonly used by network devices (Cisco, Juniper) and MDM solutions:

```
SCEP URL: https://ejbca.example.com/ejbca/publicweb/apply/scep/alias/pkiclient.exe

Operations:
  GetCACaps  — Query CA capabilities
  GetCACert  — Download CA certificate
  PKIOperation (GetCertInitial, GetCert, GetCRL, PKCSReq, CertPoll)
```

### REST API

EJBCA REST API (v1):

```bash
# Enroll a PKCS#10 CSR (authenticate with a client certificate or OAuth token)
curl -X POST https://ejbca.example.com/ejbca/ejbca-rest-api/v1/certificate/pkcs10enroll \
    --cert admin.crt --key admin.key \
    -H "Content-Type: application/json" \
    -d '{
        "certificate_request": "<PEM CSR>",
        "username": "my-service-001",
        "password": "enrollment-password",
        "include_chain": true,
        "certificate_profile_name": "TLS-Server-90Day",
        "end_entity_profile_name": "Web-Service-Enrollment",
        "certificate_authority_name": "Issuing CA 2025"
    }'
# For server-generated keys use /v1/certificate/enrollkeystore (username, password, key_alg, key_spec)

# Search for certificates
curl -X POST https://ejbca.example.com/ejbca/ejbca-rest-api/v1/certificate/search \
    -H "Authorization: Bearer <token>" \
    -d '{
        "max_number_of_results": 100,
        "criteria": [
            {"property": "STATUS", "value": "CERT_ACTIVE", "operation": "EQUAL"},
            {"property": "QUERY", "value": "api.example.com", "operation": "LIKE"}
        ]
    }'
```

---

## HSM Integration

```
EJBCA Admin → CA Functions → Crypto Tokens → Create new Crypto Token

Name: Production HSM Token
Token Type: PKCS#11 NG
PKCS#11 Library: /usr/lib/pkcs11/libpkcs11.so  (HSM vendor library)
Slot: 0  (or slot label)
PIN: (HSM partition PIN)

Generate key pair on HSM:
  Alias: RootCAKey2025
  Key Algorithm: RSA 4096 (or EC secp384r1)
  → Keys generated inside HSM, private key never exported
```

Supported HSMs:
- Thales Luna Network HSM
- Entrust nShield (formerly nCipher)
- Utimaco HSM
- AWS CloudHSM (via PKCS#11 library)
- Azure Managed HSM (via PKCS#11)
- SoftHSM2 (software HSM for testing)

---

## Kubernetes Deployment

```bash
# Install EJBCA Community via Helm
helm repo add keyfactor https://keyfactor.github.io/ejbca-community-helm/
helm install ejbca keyfactor/ejbca-community-helm \
    --namespace ejbca --create-namespace --values ejbca.yaml
# ejbca.yaml: set ejbca.useEphemeralH2Database: false and
# ejbca.env.DATABASE_JDBC_URL / DATABASE_USER / DATABASE_PASSWORD (use a Secret)

# Or EJBCA Community Docker image
docker run -d \
    -p 8080:8080 -p 8443:8443 \
    -e DATABASE_JDBC_URL=jdbc:mariadb://db:3306/ejbca \
    -e DATABASE_USER=ejbca \
    -e DATABASE_PASSWORD=ejbca \
    keyfactor/ejbca-ce:latest   # pin a specific tag outside of testing
```

---

## EJBCA in Kubernetes PKI Patterns

EJBCA as a cert-manager external issuer:

```yaml
# Keyfactor's EJBCA external issuer: github.com/Keyfactor/ejbca-cert-manager-issuer
apiVersion: ejbca-issuer.keyfactor.com/v1alpha1
kind: ClusterIssuer
metadata:
  name: ejbca-cluster-issuer
spec:
  hostname: ejbca.example.com
  ejbcaSecretName: ejbca-secret          # client cert/key or OAuth 2.0 credentials
  caBundleSecretName: ejbca-ca-secret
  certificateAuthorityName: Issuing CA 2025
  certificateProfileName: TLS-Server-90Day
  endEntityProfileName: Web-Service-Enrollment
```

For a `ClusterIssuer`, both Secrets live in the issuer's controller namespace (`ejbca-issuer-system` by default).

---

## Compliance Features

- **Common Criteria**: Enterprise releases are certified; check the certified version before relying on it for procurement
- **FIPS 140-3**: Via HSM integration; EJBCA itself is cryptographically agnostic (uses HSM for key operations)
- **Audit logging**: All CA operations logged with operator identity, timestamp, and outcome; exportable to SIEM
- **Role separation**: Separate CA Admin, RA Officer, Auditor, and Supervisor roles
- **Dual control**: Require two-person authorization for sensitive CA operations (key generation, revocation of CA)
- **ETSI/eIDAS**: Supports qualified certificate profiles for eIDAS-compliant TSPs

## Official Vendor Sources
Cite and fetch only these domains for EJBCA; anything else needs owner vetting.
- Vendor: Keyfactor (Chrome trust-policy claims: Google, `blog.google`)
- Domains: `docs.keyfactor.com`, `keyfactor.com`, `github.com/Keyfactor`, `keyfactor.github.io`
- Key pages: https://docs.keyfactor.com/ejbca/9.6/post-quantum-cryptography-keys-and-signatures , https://docs.keyfactor.com/ejbca/9.5/ejbca-security , https://docs.keyfactor.com/ejbca/latest/wildfly-32 , https://docs.keyfactor.com/ejbca/latest/supported-versions , https://docs.keyfactor.com/ejbca/latest/ejbca-release-notes-summary

## Post-Quantum Cryptography (PQC)

As of 2026-12, EJBCA supports ML-DSA-44/65/87 and ML-KEM-512/1024 (client certs only) from 9.1, SLH-DSA from 9.3, plus LMS/HSS, XMSS and composite (RSA/ECDSA/EdDSA + ML-DSA) keys; SCEP has no PQC support.

- Always create PQC CAs on HSMs listed for ML-DSA/composite and verify model and firmware; support varies per combination.
- Never enroll ML-KEM keys with PKCS#10; use CMP with encrCert POP, CRMF, or CA-generated keys (KEM keys cannot sign a CSR).
- Always load-test CRL generation with PQC keys; ML-DSA is not hash-and-sign, so large CRLs stress network HSMs.
- Never use Falcon keys in production; they are pre-standard.
- Always check for ECDSA P-256 (secp256r1/prime256v1) CA keys on CAs that browsers trust: Chrome intends to stop trusting P-256 CA keys from 2027-03-15 (Google: https://blog.google/security/keeping-https-connections-safe-in-chrome/, fetched 2026-12-05); scope for privately installed roots is not stated by Google [UNVERIFIED]. Use secp384r1 or RSA for new classical CAs.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the algorithm/version matrix, HSM list, enrollment constraints, CLI, and verification.
