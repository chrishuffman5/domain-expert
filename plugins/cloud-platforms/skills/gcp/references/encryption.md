# Google Cloud Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the project, location and services in use. Service depth: `gke` (containers plugin) and `gcp-iam` (security plugin).

Read this for: platform-wide at-rest defaults and key hierarchy, Cloud KMS key types (including ML-DSA/SLH-DSA/ML-KEM/X-Wing), CMEK/Cloud HSM/EKM, TLS defaults on googleapis.com and load balancers, VPN/Interconnect encryption, client runtime requirements for PQ.

## Storage encryption

- **On by default, AES-256, no customer action.** Data is chunked at the storage layer, each chunk gets its own AES-256 DEK (some Persistent Disks created before 2015 use AES-128); storage devices add a separate AES-256 layer; backups stay encrypted with per-file DEKs. Crypto is Tink with the FIPS 140-2 validated BoringCrypto module.
- **Key hierarchy:** DEKs are wrapped by per-service KEKs held in Google's internal Keystore (distinct from Cloud KMS), protected by a Root Keystore master key. Default keys are Google-owned and not customer-specific.
- **Customer control:** CMEK via Cloud KMS (manual or Autokey) adds customer-controlled rotation, logical separation, CMEK org policies and key-access audit logs. Protection levels: SOFTWARE, HSM (Cloud HSM), HSM single-tenant, EXTERNAL and EXTERNAL_VPC (Cloud EKM). Customer-supplied keys (CSEK) exist for some services. Always keep CMEK keys symmetric.
- **Cloud KMS purposes:** `encryption`, `raw-encryption`, `mac`, `asymmetric-signing`, `asymmetric-encryption`, `key-encapsulation`. PQ algorithms: `pq-sign-ml-dsa-44|65|87` (+ `-external-mu`), `pq-sign-slh-dsa-sha2-128s`, `pq-sign-hash-slh-dsa-sha2-128s-sha256`, `kem-xwing` (recommended hybrid), `ml-kem-768`, `ml-kem-1024`, all **SOFTWARE protection level only** (no Cloud HSM or EKM).
- Google states AES-128 and stronger symmetric encryption remains quantum-resistant, so default at-rest encryption needs no PQ migration.

## Transport encryption

- **Google network:** Google-internal service-to-service traffic uses ALTS, which uses ML-KEM key exchange. Customers do not configure it.
- **Public APIs (`*.googleapis.com`):** TLS with hybrid ML-KEM offered server-side; negotiated only when the client offers it.
- **Load balancers:** external Application and proxy Network Load Balancers offer `X25519MLKEM768` on TLS 1.3 by default since October 2026. An SSL policy with `post-quantum-key-exchange: DEFERRED` keeps it classical until October 2027. Use a RESTRICTED/MODERN SSL policy to drop TLS 1.0/1.1. Backend-leg and Cloud CDN origin PQ are not documented.
- **Private connectivity:** HA VPN is IPsec with classical key exchange only. For Interconnect, run HA VPN over Interconnect for encryption (see `references/networking.md`); MACsec for Cloud Interconnect and its PQ status were not checked in this pass [UNVERIFIED].
- **SSH:** `gcloud compute ssh`/IAP tunnels wrap SSH in TLS; SSH KEX is decided by the guest OpenSSH (OpenSSH 10 defaults to `mlkem768x25519-sha256`).

## Post-quantum status

- googleapis.com, external LBs (default since Oct 2026) and ALTS use hybrid ML-KEM; HA VPN is classical; GKE service mesh PQ is on the 2026/2027 roadmap.
- Cloud KMS ML-DSA, SLH-DSA, ML-KEM and X-Wing keys are GA (SOFTWARE level).
- Client runtimes decide: Go 1.24+ with go.mod `go` >= 1.24 (Go client libraries, Terraform google provider), OpenSSL 3.5+ (gcloud/Python on Linux), Node 22.20+/24.9+, .NET 10; Java pending JEP 527 (Candidate, unscheduled). Windows SChannel hybrid groups are off by default (see the os plugin's `windows-server` skill).
- Chrome distrusts CA ECDSA P-256 keys from 2027-03-15: plan private CA (CAS) roots on P-384 or RSA.
- Detail and probes: `references/pqc-security.md`.

## Actions

1. Audit SSL policies for `post-quantum-key-exchange: DEFERRED` and remove it; attach RESTRICTED/MODERN policies.
2. Upgrade client runtimes to the versions above and pin nothing that excludes `X25519MLKEM768`.
3. Keep CMEK symmetric; move RSA `asymmetric-encryption` uses for long-lived data to `kem-xwing`/ML-KEM envelope patterns.
4. Create new long-lived signing keys as `pq-sign-ml-dsa-65`/`87` or SLH-DSA (accepting SOFTWARE protection level) or document why HSM-only policy blocks them.
5. Encrypt Interconnect (HA VPN over Interconnect) and treat HA VPN as classical HNDL exposure.

## Verification gaps

- Certificate Authority Service ML-DSA CAs, Interconnect MACsec PQ, LB backend leg PQ: not documented as of 2026-12-05.
- Cloud KMS algorithms page does not state launch stage per algorithm (GA per Google's roadmap post).

## Sources

- https://docs.cloud.google.com/docs/security/encryption/default-encryption (fetched 2026-12-05)
- https://docs.cloud.google.com/kms/docs/algorithms (fetched 2026-12-05)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (verified 2026-12-05, earlier round)
- https://docs.cloud.google.com/load-balancing/docs/post-quantum-tls (fetched 2026-12-05, earlier round)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Chrome CA P-256 distrust; cited per round brief)
