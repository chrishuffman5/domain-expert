# Veeam: Post-Quantum Cryptography Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note (2026-12-05): the v13.1 "What's New: Security" page and the v13.1 launch blog were read. Veeam states scope at the level of NIST standard numbers only; it does not name ML-KEM parameter sets, hybrid groups or setting names, so those remain [UNVERIFIED].

## 1. Quantum exposure inventory

| Channel | Public-key use | Quantum risk | Priority |
|---|---|---|---|
| Backup server to proxy / repository / gateway (data movers) | TLS key exchange, certificate auth | Harvest-now-decrypt-later (HNDL): full backup streams can be recorded | Urgent |
| Hardened Linux repository | SSH at deployment only, then certificate-authenticated Veeam transport | HNDL on transport; SSH exposure is short if SSH is disabled after deploy | High |
| Object storage (S3-compatible, Azure Blob, capacity/archive tier) | HTTPS to the provider endpoint | HNDL of every offloaded block | Urgent for long retention |
| Backup file encryption | AES-256 data and storage keys, wrapped by a password-derived key or by a KMS (KMIP, v12+) | AES-256 is fine; the KMIP TLS channel and any RSA key wrapping are the exposure | High |
| Enterprise Manager password-loss protection | Asymmetric key pair protecting backup encryption keys | Decrypt-later of key material if the private key is classical (key algorithm not stated in the v13.1 What's New page; check the Enterprise Manager guide) [UNVERIFIED] | Medium |
| Console, REST API, Enterprise Manager web UI | TLS server certificates | HNDL on admin sessions; forgery later | Medium |
| Configuration backup (.bco) | Password-based encryption | Not quantum-vulnerable (symmetric); protect the password | Low |
| Veeam update and package signing | Vendor code signing | Forgery later (vendor's migration, not yours) | Track |

The longest-lived exposure is the capacity/archive tier: data written today may be retained 7 to 10+ years, well past the NIST IR 8547 2030 deprecation date.

## 2. Vendor PQC status

- Veeam publishes PQC material: blogs "Why Post-Quantum Cryptography Matters Now", "Looking Ahead: How Veeam is Preparing for the Quantum Future", "Post-Quantum Cryptography and Backup Readiness", and a Veeam and Entrust post on PQC for backup and recovery (located via search, not fetched).
- Veeam Backup & Replication 13.1 introduces "Hybrid FIPS + Post-Quantum Cryptography (PQC) processing": a model "that uses post-quantum algorithms (aligned with NIST FIPS 203, 204, and 205) for handshake and key exchange, while retaining FIPS-certified AES for data encryption". "PQC support is enabled on existing deployments without requiring data migration or infrastructure changes." (What's New: Security, fetched 2026-12-05). Veeam does not name the algorithms, parameter sets or hybrid groups, nor list which component channels are covered [UNVERIFIED: exact groups, channel list].
- The v13 user guide "Supported Cipher Suites and Protocols" page states TLS 1.3 with mTLS is the default on Linux-based backup servers (TLS 1.2 with mTLS also supported) and only partially supported by components on Windows Server 2022 (fetched 2026-12-05). No ML-KEM group names were found in the readable portion of that page.
- ML-DSA certificates for Veeam components: no PQC certificate statement found in the v13.1 What's New or launch blog as of 2026-12-05 (the FIPS 204/205 reference is to handshake use, not certificates).
- FIPS: "When strict FIPS compliance mode is enabled, PQC functionality is automatically disabled to ensure full adherence to FIPS requirements" (What's New: Security, fetched 2026-12-05). The v13.1 launch blog explains the PQC algorithms "are not FIPS-approved until they sit inside a CMVP-validated module boundary" and advises deciding "which posture wins before you upgrade" (fetched 2026-12-05). So FIPS mode and PQC are mutually exclusive in 13.1.

## 3. Configuration

Do not invent setting names; Veeam's v13.1 What's New names none.

1. Upgrade to Veeam Backup & Replication 13.1 or later if PQC is a requirement; PQC applies to existing deployments without data migration. Keep strict FIPS compliance mode off if you need PQC (it disables PQC), and record that trade-off for auditors. Confirm with the verification steps below, since Veeam does not document the negotiated groups.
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

- Exact v13.1 PQC scope: Veeam says "handshake and key exchange" only; whether that covers object storage, KMIP and Enterprise Manager legs, and which groups are used, is not documented [UNVERIFIED].
- FIPS-validated PQC: not available in 13.1; Veeam ties it to CMVP validation of a module containing the algorithms (launch blog, fetched 2026-12-05).
- Whether existing backup chains are protected retroactively: they are not if their keys were ever exchanged over a classical channel that was recorded; re-wrapping keys does not undo past capture.
- PQC for Veeam Backup for Microsoft 365, Kasten and Veeam ONE: no PQC statement found in the VBR 13.1 What's New or launch blog as of 2026-12-05 (those products' own docs not checked) [UNVERIFIED].

## 7. Sources

- https://www.veeam.com/blog/quantum-readiness-pqc.html (located via search 2026-12-04, not fetched)
- https://www.veeam.com/blog/post-quantum-cryptography.html (located via search 2026-12-04, not fetched)
- https://www.veeam.com/blog/post-quantum-cryptography-backup.html (located via search 2026-12-04, not fetched)
- https://www.veeam.com/blog/veeam-entrust-pqc-backup-recovery.html (located via search 2026-12-04, not fetched)
- https://helpcenter.veeam.com/docs/vbr/wn/security.html (fetched 2026-12-05)
- https://www.veeam.com/blog/veeam-data-platform-v13-1-identity-cyber-ai.html (fetched 2026-12-05)
- https://helpcenter.veeam.com/docs/vbr/userguide/cipher_suites_protocols.html?ver=13 (fetched 2026-12-05; only the TLS-version portion was readable)
- https://www.veeam.com/solution-briefs/veeam-data-platform-v13-1-federal-agencies_wp.pdf (located via search 2026-12-04, not fetched)
- https://community.veeam.com/blogs-and-podcasts-57/veeam-data-platform-13-1-why-post-quantum-cryptography-matters-for-the-future-of-data-protection-14201 (community member post, fetched 2026-12-05; names no algorithms)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups (verified by another agent in this project, 2026-12-04)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (standards; see the `overview` skill's PQC reference)
