# Google Cloud Storage: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web budget ran out during this pass. Google-wide facts were verified by sibling research passes on 2026-12-04. No GCS-specific PQC page was checked.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Client to `storage.googleapis.com` (JSON/XML API, gcloud storage, client libraries) | TLS key exchange | Harvest-now-decrypt-later (HNDL), but googleapis.com endpoints use hybrid ML-KEM (see Vendor status) | Urgent; mitigated with a capable client |
| CSEK (customer-supplied keys in request headers) | None of its own. The AES-256 key is protected only by TLS | HNDL exposes the data key if the session was classical | High |
| Encryption at rest (Google-managed or CMEK) | AES-256 | Not quantum-vulnerable | None |
| CMEK in Cloud KMS | Symmetric KMS keys wrap the data keys | Not quantum-vulnerable | None |
| V4 signed URLs | RSA-SHA256 (service account key) or HMAC-SHA256 (HMAC keys) | RSA signatures could be forged later. They are short-lived, so the main risk is long-lived service account keys | Low |
| External HTTPS load balancer with a backend bucket | Client-leg TLS | GCP load balancer PQ TLS is opt-in (sibling verification) | Medium |
| Storage Transfer Service, cross-region replication | Google-internal transport | Google-managed [UNVERIFIED] | Unknown |

## Vendor PQC status

- **googleapis.com:** Google's API front ends negotiate hybrid ML-KEM with clients that offer it (sibling verification 2026-12-04). That covers `storage.googleapis.com` [UNVERIFIED for GCS specifically; inferred from the googleapis.com-wide statement]. The client must offer the group.
- **Cloud Load Balancing:** PQ TLS is opt-in for backend buckets behind an external Application Load Balancer.
- **Cloud KMS:** quantum-safe digital signatures (ML-DSA, SLH-DSA) were announced in preview in 2025 [UNVERIFIED: not fetched in this pass]. CMEK for GCS uses symmetric keys, so this does not affect GCS encryption at rest.
- **Clients:** gcloud CLI and the Python client use the local Python/OpenSSL. OpenSSL 3.5+ offers `X25519MLKEM768` by default. The Go client library with Go 1.24+ offers `X25519MLKEM768` by default when the module's go.mod `go` line is 1.24 or later. The Java client depends on the JDK (hybrid TLS in JDK 27, JEP 527) or Conscrypt [UNVERIFIED for Conscrypt]. Node.js 22.20+/24.9+ bundles OpenSSL 3.5.

## Configuration

GCS has no server-side group setting. Make the client offer the hybrid group:

```bash
python3 -c "import ssl; print(ssl.OPENSSL_VERSION)"   # need OpenSSL 3.5+ for gcloud/Python
go version                                              # Go clients: toolchain and go.mod 'go' line >= 1.24
```

- Do not set Go `tls.Config.CurvePreferences` (or OpenSSL `Groups`) in custom transports without `X25519MLKEM768`. A pinned list silently disables PQ.
- For a backend bucket behind an external Application Load Balancer, attach an SSL policy or TLS settings that enable PQ key exchange. Field names are in the GCP load balancing docs; they were not verified here [UNVERIFIED].

## Verification

```bash
openssl s_client -connect storage.googleapis.com:443 \
  -servername storage.googleapis.com -groups X25519MLKEM768 -brief </dev/null
# Expect "Negotiated TLS1.3 group: X25519MLKEM768".
```

Cloud Audit Logs do not expose the negotiated TLS group [UNVERIFIED]. Verify on the client, or with a packet capture of ServerHello `key_share` (group 0x11EC).

## Interim hardening

- Replace CSEK with CMEK, so data keys never cross the wire. Older captured CSEK sessions from classical clients remain exposed.
- Upgrade gcloud's bundled Python/OpenSSL, the client libraries, and the language runtimes. Inventory any clients still on OpenSSL 1.1/3.0 or Go < 1.24.
- Prefer service account impersonation or Workload Identity over long-lived RSA service account keys for signed URLs. Keep signed URL lifetimes short.
- For data with a confidentiality life of 10+ years, encrypt it client-side with AES-256 (Tink) before upload.

## Gaps and roadmap

- No GCS-specific PQ statement was confirmed. Coverage is inferred from googleapis.com [UNVERIFIED].
- Signed URL algorithms are classical (RSA/HMAC). No ML-DSA signed URL option was found [UNVERIFIED].

## Sources

- googleapis.com hybrid ML-KEM, GCP load balancer PQ TLS opt-in: sibling verification 2026-12-04, per the batch spec (not refetched)
- Go 1.24 release notes: https://go.dev/doc/go1.24 (not fetched in this pass)
- AWS SDK reference guide, used only for the OpenSSL 3.5 / Node 22.20 / Python 3.14.6 runtime facts: https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
