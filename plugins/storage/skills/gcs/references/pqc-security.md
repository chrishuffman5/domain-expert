# Google Cloud Storage: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web budget ran out during this pass. Google-wide facts were verified by sibling research passes on 2026-12-04. No GCS-specific PQC page was checked.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Client to `storage.googleapis.com` (JSON/XML API, gcloud storage, client libraries) | TLS key exchange | Harvest-now-decrypt-later (HNDL), but googleapis.com endpoints use hybrid ML-KEM (see Vendor status) | Urgent; mitigated with a capable client |
| CSEK (customer-supplied keys in request headers) | None of its own. The AES-256 key is protected only by TLS | HNDL exposes the data key if the session was classical | High |
| Encryption at rest (Google-managed or CMEK) | AES-256 | Not quantum-vulnerable | None |
| CMEK in Cloud KMS | Symmetric KMS keys wrap the data keys | Not quantum-vulnerable | None |
| V4 signed URLs | RSA-SHA256 (service account key) or HMAC-SHA256 (HMAC keys) | RSA signatures could be forged later. They are short-lived, so the main risk is long-lived service account keys | Low |
| External HTTPS load balancer with a backend bucket | Client-leg TLS | `X25519MLKEM768` on by default since October 2026 unless the SSL policy sets `post-quantum-key-exchange` to `DEFERRED` | Low |
| Storage Transfer Service, cross-region replication | Google-internal transport | Google-internal service-to-service traffic uses ALTS, whose handshake is a combined elliptic-curve and ML-KEM key exchange (Google encryption-in-transit doc). No transfer-specific statement was found | Low |

## Vendor PQC status

- **googleapis.com:** "Google Cloud API endpoints now offer quantum-safe key exchange... These endpoints include google.com and *.googleapis.com, and both have implemented NIST-standardized ML-KEM (FIPS 203) in hybrid mode" (Google Cloud PQC roadmap blog, 2026-08-11, https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap, fetched 2026-12-05). That includes `storage.googleapis.com` by hostname. Google publishes no separate GCS statement. The client must offer the group. The same roadmap lists the "Cloud Storage SDK" and Storage Transfer Service under "confidential data transfers" for 2026/2027.
- **Cloud Load Balancing:** Application and proxy Network Load Balancers offer `X25519MLKEM768` (TLS 1.3) **by default since October 2026**. The SSL policy field `post-quantum-key-exchange` set to `DEFERRED` turns it off until October 2027, after which it is always on (https://docs.cloud.google.com/load-balancing/docs/post-quantum-tls, fetched 2026-12-05). The page lists load balancer types, not backend types. A backend bucket uses the global external or classic Application Load Balancer, both of which are listed.
- **Cloud KMS:** ML-KEM, ML-DSA, and SLH-DSA are generally available. Quantum-safe key import (BYOK) is on the 2026 roadmap (roadmap blog, fetched 2026-12-05). CMEK for GCS uses symmetric keys, so this does not affect GCS encryption at rest.
- **Clients:** gcloud CLI and the Python client use the local Python/OpenSSL. OpenSSL 3.5+ offers `X25519MLKEM768` by default. The Go client library with Go 1.24+ offers `X25519MLKEM768` by default when the module's go.mod `go` line is 1.24 or later. The Java client depends on the JDK (JDK hybrid TLS is pending JEP 527, a Candidate with no target release as of 2026-12) or Conscrypt [UNVERIFIED for Conscrypt]. Node.js 22.20+/24.9+ bundles OpenSSL 3.5.

## Configuration

GCS has no server-side group setting. Make the client offer the hybrid group:

```bash
python3 -c "import ssl; print(ssl.OPENSSL_VERSION)"   # need OpenSSL 3.5+ for gcloud/Python
go version                                              # Go clients: toolchain and go.mod 'go' line >= 1.24
```

- Do not set Go `tls.Config.CurvePreferences` (or OpenSSL `Groups`) in custom transports without `X25519MLKEM768`. A pinned list silently disables PQ.
- For a backend bucket behind an external Application Load Balancer, PQ key exchange is on by default. Never set the SSL policy's `post-quantum-key-exchange` field to `DEFERRED` except as a short-lived compatibility workaround (it is honored only until October 2027).

## Verification

```bash
openssl s_client -connect storage.googleapis.com:443 \
  -servername storage.googleapis.com -groups X25519MLKEM768 -brief </dev/null
# Expect "Negotiated TLS1.3 group: X25519MLKEM768".
```

No Google documentation was found that records the negotiated TLS group in Cloud Audit Logs or load balancer logs (checked 2026-12-05). Verify on the client, or with a packet capture of ServerHello `key_share` (group 0x11EC).

## Interim hardening

- Replace CSEK with CMEK, so data keys never cross the wire. Older captured CSEK sessions from classical clients remain exposed.
- Upgrade gcloud's bundled Python/OpenSSL, the client libraries, and the language runtimes. Inventory any clients still on OpenSSL 1.1/3.0 or Go < 1.24.
- Prefer service account impersonation or Workload Identity over long-lived RSA service account keys for signed URLs. Keep signed URL lifetimes short.
- For data with a confidentiality life of 10+ years, encrypt it client-side with AES-256 (Tink) before upload.

## Gaps and roadmap

- No GCS-specific PQ statement exists. Coverage comes from the *.googleapis.com statement, so confirm it with the Verification test.
- The Cloud Storage SDK and Storage Transfer Service PQ work is on the 2026/2027 roadmap.
- Signed URL algorithms are classical (RSA/HMAC). No ML-DSA signed URL option was found [UNVERIFIED].

## Sources

- Google Cloud blog, "PQC in Plaintext: Google Cloud's post-quantum cryptography roadmap" (2026-08-11): https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-05)
- Cloud Load Balancing, Post-quantum TLS: https://docs.cloud.google.com/load-balancing/docs/post-quantum-tls (fetched 2026-12-05)
- Google Cloud, Encryption in transit (ALTS hybrid ML-KEM): https://docs.cloud.google.com/docs/security/encryption-in-transit (fetched 2026-12-05)
- Go 1.24 release notes: https://go.dev/doc/go1.24 (not fetched in this pass)
- AWS SDK reference guide, used only for the OpenSSL 3.5 / Node 22.20 / Python 3.14.6 runtime facts: https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
