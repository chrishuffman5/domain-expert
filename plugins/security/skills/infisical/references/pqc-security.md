# Infisical: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Clients (CLI, SDKs, K8s operator, agent, browser) to Infisical API | TLS 1.3/1.2 key exchange | Harvest-now-decrypt-later (HNDL) on every secret fetched | Urgent |
| Self-hosted TLS termination (ALB, NGINX, ingress) | Whatever that device offers | HNDL if classical | Urgent |
| Data at rest (secrets, KMS keys) | AES-256-GCM under project keys | Not quantum-vulnerable at 256 bits | None |
| Self-hosted root `ENCRYPTION_KEY` | Symmetric; may be only 128-bit if generated with `openssl rand -hex 16` | 128-bit keys lose margin against Grover; rotate to 256-bit | Medium |
| Legacy E2E projects (pre-KMS) | Project keys wrapped with X25519 | HNDL: stored wrapped keys break later | High |
| Infisical PKI / Certificate Manager CAs and certs | RSA/ECDSA or ML-DSA | Forgery later for classical CAs; long-lived roots matter | Medium |
| Infisical KMS sign/verify keys | RSA-4096, ECDSA, Ed25519, or ML-DSA | Forgery later for classical keys | Medium |
| Machine identity auth (Universal Auth secrets, JWT/OIDC, AWS IAM, Kubernetes tokens) | Bearer secrets over TLS; external signer validation | HNDL via TLS; forgery inherited from the external issuer | Medium |
| Dynamic secrets / rotation to databases and clouds | Target system's TLS | HNDL on new credentials; decided by the target | High |
| Gateway (mTLS tunnel into private networks) | mTLS | HNDL [UNVERIFIED: no PQ statement for the Gateway tunnel] | High |
| Postgres / Redis backing stores (self-hosted) | Their TLS | HNDL on encrypted blobs only (data is AES-256-GCM inside) | Low |

## Vendor PQC status

From Infisical's "Post-quantum readiness" page:

| Area | Post-quantum | Setup |
|---|---|---|
| Data at rest | Yes (AES-256-GCM) | None, except legacy projects |
| Data in transit, Infisical Cloud (US, EU) and dedicated | Yes, `X25519MLKEM768` | None; the client must support the group |
| Data in transit, self-hosted | Yes | Configure your load balancer or ingress |
| Signatures in Certificate Manager and KMS | Yes, ML-DSA-44/65/87 | Choose an ML-DSA key (Enterprise plan) |

- **Clients that offer `X25519MLKEM768`** (vendor list): the Infisical CLI, current Chrome/Edge/Firefox/Safari, apps built with Go 1.24+, and apps using OpenSSL 3.5+. TLS 1.2 connections and clients without the group use classical key exchange. Node SDK users need Node 22.20+/24.9+ (bundled OpenSSL 3.5) [UNVERIFIED for Infisical specifically; Node versions per AWS SDK guidance].
- **Legacy projects** still use the original end-to-end scheme, with project keys protected by X25519. Infisical is moving them to KMS encryption, automatically where possible. On Infisical Cloud, owners of projects that cannot move automatically get 60 days to migrate or export, then the projects are deleted. Self-hosted projects are never deleted automatically.
- **Certificate Manager**: internal CAs and certificates with `keyAlgorithm` `ML-DSA-44`, `ML-DSA-65`, or `ML-DSA-87`. PQC certificates are signature-only: `keyEncipherment`, `keyAgreement`, and `dataEncipherment` usages return an error.
- **KMS**: `sign-verify` keys support ML-DSA-44/65/87 (Enterprise). `encrypt-decrypt` keys are AES-256-GCM (default) or AES-128-GCM. There is no ML-KEM key type.
- **Not found:** SLH-DSA/LMS/XMSS, composite certificates, PQC SSH certificates, or FIPS validation of the ML-DSA implementation.

## Configuration

**Self-hosted TLS termination (from Infisical's production hardening guide):**

- AWS ALB: set the HTTPS listener security policy to `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`.
- NGINX built with OpenSSL 3.5+: offers `X25519MLKEM768` by default. If you set `ssl_ecdh_curve`, keep the hybrid group:

```nginx
ssl_protocols TLSv1.3 TLSv1.2;
ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1:secp384r1;
```

- Other ingresses (Envoy, Traefik, HAProxy, cloud LBs): enable the vendor's hybrid ML-KEM group. The decision sits there, not in Infisical.

**ML-DSA root CA (Certificate Manager API):**

```bash
curl --request POST \
  --url https://your-infisical-instance.com/api/v1/pki/ca \
  --header 'Authorization: Bearer <access-token>' \
  --header 'Content-Type: application/json' \
  --data '{"type":"root","commonName":"My PQC Root CA","keyAlgorithm":"ML-DSA-65","notAfter":"2035-01-01"}'
```

In the UI: Internal CA, then the **Key Algorithm** dropdown, then ML-DSA-44 (NIST level 2), ML-DSA-65 (level 3), or ML-DSA-87 (level 5).

**KMS ML-DSA key:** create a key with usage `sign-verify` and an ML-DSA algorithm in the UI or create-key API (Enterprise plan). You cannot change a key's algorithm after creation; create a new key and switch callers.

**Root encryption key:** use a full 256-bit `ENCRYPTION_KEY`. If yours came from `openssl rand -hex 16` (128 bits of entropy), follow Infisical's "Rotating the encryption key" guide.

## Verification

```bash
# Infisical Cloud or your self-hosted LB (OpenSSL 3.5+)
openssl s_client -connect app.infisical.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep 'Negotiated TLS1.3 group'
# Expect: Negotiated TLS1.3 group: X25519MLKEM768
# A handshake failure alert means the server does not offer the group.

# Check a CA or leaf certificate's algorithm
openssl x509 -in ca.pem -noout -text | grep -E 'Public Key Algorithm|Signature Algorithm'
```

Also check that the clients you run (CLI build, SDK runtime) are on Go 1.24+ or OpenSSL 3.5+. A PQ-capable server does not help a classical client.

## Interim hardening

- Always require TLS 1.3 at the ingress where clients allow it. Hybrid groups do not exist in TLS 1.2.
- Migrate or export legacy E2E projects now. Rotate any secret that lived in one, because captured wrapped keys stay breakable.
- Prefer Infisical KMS or an external KMS/HSM for the root key on self-hosted deployments, and keep it 256-bit.
- Keep classical CA lifetimes short and use certificate templates with short TTLs so moving to ML-DSA is a re-issue.
- For dynamic secrets and rotation targets (databases, cloud IAM), check each target's TLS stack. Infisical cannot add PQ protection to those links.

## Gaps and roadmap

- No ML-KEM or hybrid KEM key type in Infisical KMS. Encryption keys are AES only (which is fine for symmetric use).
- PQ status of the Gateway mTLS tunnel and of outbound connections from Infisical to integrations is not documented [UNVERIFIED].
- ML-DSA is Enterprise-only. Community self-hosted users get PQ TLS only through their own ingress.
- No published roadmap for composite (ML-DSA + ECDSA) certificates [UNVERIFIED].

## Sources

- https://infisical.com/docs/internals/post-quantum (fetched 2026-12-04 via https://github.com/Infisical/infisical/blob/main/docs/internals/post-quantum.mdx)
- https://infisical.com/docs/documentation/platform/pki/reference/pqc-algorithms (fetched 2026-12-04 via the docs source in GitHub)
- https://infisical.com/docs/self-hosting/guides/production-hardening#post-quantum-key-exchange (fetched 2026-12-04 via the docs source in GitHub)
- https://infisical.com/docs/documentation/platform/kms/keys (fetched 2026-12-04 via the docs source in GitHub)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (secondary: Node.js OpenSSL 3.5 versions; fetched 2026-12-04)
- https://csrc.nist.gov/pubs/fips/203/final, https://csrc.nist.gov/pubs/fips/204/final (standards)
