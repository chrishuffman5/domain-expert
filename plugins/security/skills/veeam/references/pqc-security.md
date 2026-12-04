# Veeam: Post-Quantum Cryptography Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared fetch and search budgets ran out during this pass. Veeam's PQC pages were located by search (titles and URLs below) but not read, so every Veeam-specific algorithm, version or setting claim below is [UNVERIFIED]. Read the "What's New: Security" and "Supported Cipher Suites and Protocols" pages for your build before acting.

## 1. Quantum exposure inventory

| Channel | Public-key use | Quantum risk | Priority |
|---|---|---|---|
| Backup server to proxy / repository / gateway (data movers) | TLS key exchange, certificate auth | Harvest-now-decrypt-later (HNDL): full backup streams can be recorded | Urgent |
| Hardened Linux repository | SSH at deployment only, then certificate-authenticated Veeam transport | HNDL on transport; SSH exposure is short if SSH is disabled after deploy | High |
| Object storage (S3-compatible, Azure Blob, capacity/archive tier) | HTTPS to the provider endpoint | HNDL of every offloaded block | Urgent for long retention |
| Backup file encryption | AES-256 data and storage keys, wrapped by a password-derived key or by a KMS (KMIP, v12+) | AES-256 is fine; the KMIP TLS channel and any RSA key wrapping are the exposure | High |
| Enterprise Manager password-loss protection | Asymmetric key pair protecting backup encryption keys | Decrypt-later of key material if the private key is classical [UNVERIFIED key algorithm] | Medium |
| Console, REST API, Enterprise Manager web UI | TLS server certificates | HNDL on admin sessions; forgery later | Medium |
| Configuration backup (.bco) | Password-based encryption | Not quantum-vulnerable (symmetric); protect the password | Low |
| Veeam update and package signing | Vendor code signing | Forgery later (vendor's migration, not yours) | Track |

The longest-lived exposure is the capacity/archive tier: data written today may be retained 7 to 10+ years, well past the NIST IR 8547 2030 deprecation date.

## 2. Vendor PQC status

- Veeam publishes PQC material: blogs "Why Post-Quantum Cryptography Matters Now", "Looking Ahead: How Veeam is Preparing for the Quantum Future", "Post-Quantum Cryptography and Backup Readiness", a Veeam and Entrust post on PQC for backup and recovery, and a community post "Veeam Data Platform 13.1: why post-quantum cryptography matters" (all located via search, not read).
- Veeam Backup & Replication 13.1 (2026) appears to be the release that introduces PQC capabilities, per the community post and the v13.1 federal agencies brief title [UNVERIFIED: which channels, which algorithms (ML-KEM hybrid vs pure), whether on by default].
- The v13 user guide has a "Supported Cipher Suites and Protocols" page; check it for any ML-KEM group names before configuring anything [UNVERIFIED contents].
- ML-DSA certificates for Veeam components: no statement found [UNVERIFIED].
- FIPS 140-3 validation of any Veeam PQC module: no statement found [UNVERIFIED]. Veeam has a FIPS-compliant mode; whether it permits ML-KEM groups is unknown [UNVERIFIED].

## 3. Configuration

Do not invent setting names. Until the v13.1 docs are read:

1. Upgrade to Veeam Backup & Replication 13.1 or later if PQC is a requirement, and read its What's New security page for the exact PQC toggle and defaults [UNVERIFIED].
2. Object storage: PQC on the HTTPS leg is decided by the Veeam gateway's TLS stack (Windows SChannel on Windows gateways, the OS OpenSSL on Linux) and by the provider endpoint. Windows SChannel hybrid groups (X25519_MLKEM768 and others) shipped in 2026 updates and are off by default (see Microsoft "TLS supported groups"). Linux gateways on OpenSSL 3.5+ (RHEL 10.1+, Debian 13, Ubuntu 26.04) offer X25519MLKEM768 by default if the application uses OpenSSL defaults [UNVERIFIED for Veeam's Linux components].
3. KMS: if using KMIP, the TLS channel to the KMS and the KMS's own wrapping keys are the exposure. Prefer a KMS that wraps with AES-256 internally; check the KMS vendor's PQC status (see the `vault` skill and cloud KMS skills; AWS KMS endpoints accept hybrid ML-KEM TLS).
4. Hardened repository: keep SSH disabled after deployment; if SSH must stay, use OpenSSH 10.0+ (default `mlkem768x25519-sha256`) or set `KexAlgorithms mlkem768x25519-sha256,sntrup761x25519-sha512` in `sshd_config`.

## 4. Verification

```bash
# Console / REST API endpoint (needs OpenSSL 3.5+ on the client). A completed
# handshake with Negotiated group X25519MLKEM768 proves hybrid PQC on that port.
openssl s_client -connect vbr.example.com:9419 -groups X25519MLKEM768 -brief </dev/null

# Hardened repository SSH (should be closed; if open, check offered KEX)
ssh -Q kex | grep mlkem
nmap -p22 --script ssh2-enum-algos repo.example.com

# Data mover traffic (Veeam-proprietary framing over TLS; openssl s_client may not work)
# Capture and look for the X25519MLKEM768 codepoint 0x11ec in supported_groups/key_share:
tshark -i eth0 -Y 'tls.handshake.type == 1' -T fields -e ip.dst -e tls.handshake.extensions_supported_group
```

Port 9419 is the v11+ REST API default; adjust for your build. Check object-storage legs from the gateway host with the same `openssl s_client` test against the provider endpoint.

## 5. Interim hardening (applies now)

- Keep backup file encryption on (AES-256) and external KMS; move key custody off the backup server.
- Restrict data mover and KMIP traffic to dedicated, segmented networks so it is harder to record in bulk.
- Keep the capacity/archive tier inside a private link (VPC endpoint/Private Link) rather than the internet where possible.
- Rotate KMS master keys on a schedule; Veeam re-wraps data keys without re-encrypting backup data.
- Keep immutable copies (hardened repository, object lock); immutability does not stop decryption but preserves recoverability.
- Track Veeam's PQC roadmap in your crypto inventory, with retention period per repository as the priority field.

## 6. Gaps and roadmap

- Exact v13.1 PQC scope (component TLS vs object storage vs KMIP vs key wrapping) [UNVERIFIED].
- Whether existing backup chains are protected retroactively: they are not if their keys were ever exchanged over a classical channel that was recorded; re-wrapping keys does not undo past capture.
- PQC for Veeam Backup for Microsoft 365, Kasten and Veeam ONE: no statement found [UNVERIFIED].

## 7. Sources

- https://www.veeam.com/blog/quantum-readiness-pqc.html (located via search 2026-12-04, not fetched)
- https://www.veeam.com/blog/post-quantum-cryptography.html (located via search 2026-12-04, not fetched)
- https://www.veeam.com/blog/post-quantum-cryptography-backup.html (located via search 2026-12-04, not fetched)
- https://www.veeam.com/blog/veeam-entrust-pqc-backup-recovery.html (located via search 2026-12-04, not fetched)
- https://helpcenter.veeam.com/docs/vbr/wn/security.html (located via search 2026-12-04, not fetched)
- https://helpcenter.veeam.com/docs/vbr/userguide/cipher_suites_protocols.html?ver=13 (located via search 2026-12-04, not fetched)
- https://www.veeam.com/solution-briefs/veeam-data-platform-v13-1-federal-agencies_wp.pdf (located via search 2026-12-04, not fetched)
- https://community.veeam.com/blogs-and-podcasts-57/veeam-data-platform-13-1-why-post-quantum-cryptography-matters-for-the-future-of-data-protection-14201 (vendor community, located via search 2026-12-04, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups (verified by another agent in this project, 2026-12-04)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (standards; see the `overview` skill's PQC reference)
