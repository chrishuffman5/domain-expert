# RHEL Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

RHEL is a crypto provider for everything that runs on it: OpenSSL, GnuTLS, NSS, OpenSSH, libssh, libreswan, Go and Sequoia-PGP are all shipped and policy-controlled by the OS through `update-crypto-policies`. Getting PQC right on RHEL means picking the right minor release and crypto policy, not configuring each application.

## Quantum exposure inventory

| Use of public-key crypto on RHEL | Component | Threat | Priority |
|---|---|---|---|
| TLS client/server (httpd, nginx, curl, dnf to the CDN, Go services) | OpenSSL, GnuTLS, NSS, Go | Harvest-now-decrypt-later (HNDL) on key exchange | Urgent |
| SSH administration, scp/sftp, Ansible | OpenSSH, libssh | HNDL on key exchange | Urgent |
| IPsec site-to-site / host-to-host | libreswan (IKEv2) | HNDL on key exchange | Urgent |
| TLS server certificates, client certs (mTLS), IdM/FreeIPA CA | OpenSSL, NSS, Dogtag | Forgery later (authentication) | Medium |
| SSH host and user keys | OpenSSH | Forgery later | Medium |
| RPM package signing, container image signing | rpm + Sequoia-PGP, Podman/containers-image | Forgery of long-lived roots | Medium-high (long-lived keys) |
| Secure Boot chain (shim, GRUB2, kernel, modules) | UEFI/shim | Forgery of firmware/boot trust | High impact, vendor-controlled |
| Kerberos/IdM tickets, PKINIT | krb5, IdM | Mixed | Wait for standards |
| LUKS disk encryption | cryptsetup (AES-256) | Symmetric only | Already PQ-ready per Red Hat |

## Vendor PQC status by version

| RHEL | Status | Notes |
|---|---|---|
| 8 | No PQC support found in Red Hat PQC documentation as of 2026-12-04 | OpenSSL 1.1.1 base; use interim hardening below |
| 9.0 - 9.6 | No PQC in system crypto libraries found in vendor docs | Interim hardening only |
| 9.7 | Opt-in only. OpenSSL 3.5 LTS and an updated NSS support hybrid ML-KEM; enable with `DEFAULT:PQ`. OpenSSH in 9.7 does NOT have ML-KEM key exchange. OpenSSL-based components can use hybrid ML-KEM in FIPS mode with a certified module | Red Hat 9.7 blog, Red Hat PQC page |
| 10.0 | Technology Preview only. ML-KEM in TLS for OpenSSL (via `oqsprovider`), GnuTLS and NSS; `mlkem768x25519-sha256` in OpenSSH; ML-DSA via `oqsprovider` only. Enable with `crypto-policies-pq-preview` + `DEFAULT:TEST-PQ`. Uses non-standard names/formats that do not interoperate with 10.1+ | Red Hat RHEL 10 PQC blog, interoperability KB |
| 10.1 | Generally available. PQC enabled by default in all predefined policy levels (Security hardening guide); DEFAULT enables and prefers hybrid ML-KEM for TLS 1.3 (OpenSSL 3.5, GnuTLS, NSS, Go) and SSH (OpenSSH 9.9). ML-DSA signatures/certificates supported in OpenSSL, GnuTLS, NSS (not Go). RPM signing is PQ-ready (hybrid ML-DSA-87+Ed448 v6 signatures via Sequoia-PGP). `NO-PQ` subpolicy turns PQC off | Red Hat 10.1 blog, PQC page, security hardening guide |
| 10.2 | Adds `mlkem768nistp256-sha256` and `mlkem1024nistp384-sha384` to OpenSSH 9.9p1 (implementation from OpenSSL), PQ key exchange in libreswan IKEv2 initial exchange, Podman image signing PQ-capable via Sequoia-PGP, sealed bootc images (Technology Preview) | Red Hat PQC page, interoperability KB |

**FIPS.** In RHEL 10.1/10.2 the PQC algorithms live in the OpenSSL `default` provider, not the `fips` provider. In FIPS mode only hybrids built on FIPS-approved curves work: `SecP256r1MLKEM768` and `SecP384r1MLKEM1024`. `X25519MLKEM768` and `mlkem768x25519-sha256` are not usable in FIPS mode. FIPS 140-3 validation of the PQC primitives is in progress; until it completes, strict-FIPS customers choose between FIPS and full PQC.

**Public CAs.** No public CA issues ML-DSA certificates yet; use a private CA or self-signed ML-DSA certs for internal mTLS pilots.

## Configuration

### Algorithm names (exact vendor spellings)

| Library (RHEL 10.1/10.2) | Hybrid TLS groups (codepoint) |
|---|---|
| OpenSSL 3.5 | `SecP256r1MLKEM768` (4587), `X25519MLKEM768` (4588), `SecP384r1MLKEM1024` (4589); `X448MLKEM1024` not supported |
| GnuTLS 3.8.10 (10.2) | `GROUP-SECP256R1-MLKEM768`, `GROUP-X25519-MLKEM768`, `GROUP-SECP384R1-MLKEM1024` |
| NSS 3.124.0 (10.2) | `secp256r1mlkem768`, `x25519mlkem768`, `secp384r1mlkem1024` |
| Go 1.26 (10.2) | `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024` |

OpenSSH KEX: `mlkem768x25519-sha256`, `sntrup761x25519-sha512`, `sntrup761x25519-sha512@openssh.com` (10.0+); plus `mlkem768nistp256-sha256`, `mlkem1024nistp384-sha384` (10.2).

### Policy commands

```bash
# RHEL 10.1+ : PQC is already on in DEFAULT. Confirm, do not re-enable.
update-crypto-policies --show                 # expect DEFAULT (or DEFAULT:<modules>)
grep -E 'MLKEM|MLDSA|KEM-ECDH' /etc/crypto-policies/state/CURRENT.pol

# RHEL 10.1+ : opt OUT only for a proven interop break (middlebox, legacy peer)
update-crypto-policies --set DEFAULT:NO-PQ && reboot

# RHEL 9.7 : opt IN (OpenSSL- and NSS-based apps; not OpenSSH)
update-crypto-policies --set DEFAULT:PQ && reboot

# RHEL 10.0 only (Technology Preview; name subject to change)
dnf install crypto-policies-pq-preview crypto-policies-scripts
update-crypto-policies --set DEFAULT:TEST-PQ && reboot
dnf install oqsprovider                        # only if you need ML-DSA in OpenSSL on 10.0
```

- Always reboot (or restart every TLS/SSH service) after a policy change; running daemons keep the old configuration.
- Never hand-edit `KexAlgorithms` or OpenSSL `Groups` per service on RHEL 10.1+; per-service overrides drift from the policy and silently lose PQC on the next policy update. Use a custom policy module (`/etc/crypto-policies/policies/modules/*.pmod`) if you need to change group ordering.
- On RHEL 10.0, TEST-PQ enables only ML-KEM in SSH; NTRU Prime (`sntrup761x25519-sha512`) must be configured manually if wanted.
- Custom libssh-based servers need libssh 0.12.0 for ML-KEM.

### ML-DSA certificates (private PKI pilots, 10.1+)

```bash
openssl genpkey -algorithm ML-DSA-65 -out mldsa.key
openssl req -new -x509 -key mldsa.key -subj "/CN=pqc-test" -days 30 -out mldsa.crt
openssl x509 -in mldsa.crt -noout -text | grep 'Signature Algorithm'
```

Keep a classical (ECDSA/RSA) certificate chain for any client that is not RHEL 10.1+. Go on RHEL has no ML-DSA before 10.3.

## Verification

```bash
openssl version                                   # 3.5.x on 9.7 and 10.1+
openssl list -kem-algorithms | grep -i ML-KEM
openssl list -signature-algorithms | grep -i ML-DSA
openssl s_client -connect host:443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>&1 | grep -iE 'Negotiated TLS1.3 group|Server Temp Key'
# FIPS-mode host: test the FIPS-usable hybrid instead
openssl s_client -connect host:443 -groups SecP256r1MLKEM768 </dev/null 2>&1 | grep -i group

ssh -Q kex | grep -E 'mlkem|sntrup'
ssh -v user@host exit 2>&1 | grep 'kex: algorithm'   # expect mlkem768x25519-sha256 (non-FIPS)
sshd -T | grep -i kexalgorithms

cat /proc/sys/crypto/fips_enabled
rpm -Kv <pkg>.rpm | head -3                       # 10.1+: look for "V6 ML-DSA-87+Ed448/SHA512 Signature"
```

The bundled script `scripts/versions/10/11-pqc-crypto-audit.sh` automates most of these checks read-only.

## Interim hardening (RHEL 8, 9.0-9.6, or FIPS-strict hosts)

- Plan the move to 9.7+ (opt-in) or 10.1+ (default) as the actual PQC remediation; there is no supported PQC path on RHEL 8.
- Use TLS 1.3 only where peers allow it; hybrid ML-KEM groups are TLS 1.3-only, so TLS 1.2 peers will never get PQC.
- Front legacy-only services with a reverse proxy running on RHEL 10.1+ so the internet-facing handshake is hybrid.
- Prefer AES-256-GCM / ChaCha20 for bulk and AES-256 for LUKS; Red Hat lists LUKS as PQ-ready.
- Shorten certificate lifetimes and automate renewal (certmonger, ACME) so a later switch to ML-DSA is a re-issue, not a project.
- Inventory: record per host the RHEL minor, crypto policy, FIPS state, and every service with a hand-set cipher/group/KEX list.

## Gaps and roadmap

- FIPS 140-3 validation of ML-KEM/ML-DSA in the RHEL `fips` provider: in progress, no date published.
- OpenSSH ML-DSA user/host authentication: not implemented; under IETF discussion.
- libreswan: PQ only in the initial IKEv2 exchange; PQ re-keying not supported yet (10.2).
- Kerberos/IdM PQ signing and PKINIT ML-KEM: waiting on IETF standards.
- Secure Boot chain (UEFI, shim, GRUB2, kernel) quantum-forgery protection: under active development.
- Go ML-DSA: RHEL 10.3 ships Go 1.27 with ML-KEM and ML-DSA in TLS in the standard library (https://developers.redhat.com/articles/2026/11/11/new-for-developers-in-rhel-10-3-and-9-9); 10.2 and earlier do not.
- SSH GSSAPI key exchange with PQ: under development.
- RHEL 10.0 TP formats (oqsprovider names, draft Go/NSS codepoints) do not interoperate with 10.1+; upgrade rather than mixing.

## Sources

- https://access.redhat.com/security/pqc/rhel (fetched 2026-12-04; re-fetched 2026-12-05, consistent)
- https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html-single/security_hardening/index (fetched 2026-12-05; NO-PQ subpolicy and CURRENT.pol check confirmed)
- https://www.redhat.com/en/blog/whats-new-post-quantum-cryptography-rhel-101 (fetched 2026-12-04)
- https://www.redhat.com/en/blog/post-quantum-cryptography-red-hat-enterprise-linux-10 (fetched 2026-12-04)
- https://www.redhat.com/en/blog/prepare-post-quantum-future-rhel-97 (fetched 2026-12-04)
- https://access.redhat.com/node/7119430 , "Interoperability of RHEL 10 post-quantum cryptography" (fetched 2026-12-04)
- https://docs.redhat.com/ko/documentation/Red_Hat_Enterprise_Linux/10/html/security_hardening/disabling-post-quantum-algorithms-system-wide (fetched 2026-12-04; same section exists in the English RHEL 10 Security hardening guide)
- https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final (standards for ML-KEM / ML-DSA; not re-fetched in this pass)
