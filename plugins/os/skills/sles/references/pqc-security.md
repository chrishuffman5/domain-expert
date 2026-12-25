# SLES Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

SLES provides the crypto libraries (OpenSSL, GnuTLS, mozilla-nss, libgcrypt, leancrypto, liboqs, Go, OpenSSH, strongSwan) and the `crypto-policies` framework that every service on the host inherits. SUSE's stated strategy is "quick adoption of both standards and upstream implementations", delivered through new releases and maintenance updates.

## Quantum exposure inventory

| Surface | Component | Threat | Priority |
|---|---|---|---|
| TLS servers/clients (Apache, nginx, Postfix, zypper to SCC/RMT, SUSE Manager, Rancher agents) | OpenSSL, GnuTLS, NSS, Go | Harvest-now-decrypt-later (HNDL) | Urgent |
| SSH administration, SAP/HA node-to-node SSH, Salt-SSH | OpenSSH | HNDL | Urgent |
| IPsec (strongSwan IKEv2) | strongSwan | HNDL | Urgent |
| NFS over TLS (15 SP6+) | ktls / tlshd | HNDL | Urgent where used |
| TLS/mTLS certificates, SUSE Manager CA | OpenSSL | Forgery later | Medium |
| RPM signing (SUSE build key, 4096-bit RSA since 15 SP5) | rpm/gpg | Forgery of long-lived repo trust | Medium-high, vendor-controlled |
| Secure Boot (shim, GRUB2, kernel) | shim | Forgery of boot trust | High impact, vendor-controlled |
| Btrfs snapshots and LUKS volumes holding private keys | storage | Key exposure via retained snapshots | Operational (see `btrfs-snapper` skill) |

## Vendor PQC status by version

From SUSE's end-of-2025 PQC status table:

| Product | ML-KEM | ML-DSA | SLH-DSA | Hybrid TLS `x25519mlkem768` | SSH ML-KEM |
|---|---|---|---|---|---|
| SLES 15 SP6 / SP7, SL Micro 6.0/6.1 | OpenSSL 3 + oqs provider, liboqs | OpenSSL 3 + oqs provider, liboqs, Go 1.24+ | OpenSSL 3 + oqs provider | Go 1.24+, mozilla-nss | Not available (needs OpenSSH 10; "not yet available in SUSE Linux Enterprise products") |
| SLES 16.0, SL Micro 6.2 | native OpenSSL, GnuTLS, mozilla-nss, libgcrypt, leancrypto | native OpenSSL, GnuTLS, leancrypto, liboqs | native OpenSSL, leancrypto | OpenSSL, GnuTLS, mozilla-nss, Go 1.24+ | Not available per the same statement |

- SLES 15 SP6 ships OpenSSL 3.1.4 and SP7 ships 3.2.3, neither with native ML-KEM; PQC in OpenSSL there comes only via the oqs provider (OpenSSL before 3.5 used liboqs through a provider).
- SLES 16.0 lists ML-KEM/ML-DSA/SLH-DSA in "openssl" without the oqs provider, consistent with an OpenSSL 3.5-series base [UNVERIFIED exact version].
- Whether SLES 16.0 enables the hybrid TLS group by default, and whether `crypto-policies` on SLES has a PQ subpolicy, is not stated by SUSE [UNVERIFIED]. Measure it with the verification commands below.
- FIPS: SUSE notes that FIPS 203/204/205 are available for FIPS 140-3 validation; no SUSE FIPS certificate covering ML-KEM/ML-DSA was found as of 2026-12-04 [UNVERIFIED].
- IKEv2: strongSwan implements the draft hybrid ML-KEM-768/X25519 key exchange (SUSE statement; version per product not stated).

## Configuration

```bash
# What does this host actually have?
cat /etc/os-release; openssl version; ssh -V; rpm -q openssl-3 gnutls mozilla-nss libgcrypt20 crypto-policies
openssl list -kem-algorithms | grep -i ML-KEM
openssl list -providers

# SLES 16: if the hybrid group is available but not preferred, set it explicitly per service
# nginx
ssl_protocols TLSv1.3 TLSv1.2;
ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1;
# Apache mod_ssl
SSLOpenSSLConfCmd Groups X25519MLKEM768:X25519:prime256v1
```

- Always move internet-facing TLS terminators to SLES 16.0 (or front 15 SP7 hosts with a SLES 16 / PQC-capable proxy) for ML-KEM; SP7 OpenSSL 3.2.3 cannot do it natively.
- Never run the oqs provider in production on 15 SP6/SP7 for TLS interop without testing; it predates standardized codepoints in some versions [UNVERIFIED] and is not part of any FIPS boundary.
- Always keep a classical fallback group after the hybrid; SP6/SP7 peers do not offer ML-KEM in OpenSSL.
- For SSH, keep the OpenSSH default KEX list (which includes `sntrup761x25519-sha512@openssh.com` on OpenSSH 9.x [UNVERIFIED for SUSE builds]) and never pin `curve25519-sha256` alone.
- Use `update-crypto-policies --set FUTURE` only after checking it does not drop the hybrid groups [UNVERIFIED]; check `/etc/crypto-policies/back-ends/opensslcnf.config` for the group list it generates.

## Verification

```bash
openssl s_client -connect host:443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>&1 | grep -iE 'group|Temp Key'
grep -i -E 'groups|mlkem' /etc/crypto-policies/back-ends/opensslcnf.config
ssh -Q kex | grep -E 'mlkem|sntrup'
ssh -v user@host exit 2>&1 | grep 'kex: algorithm'
sshd -T | grep -i kexalgorithms
cat /proc/sys/crypto/fips_enabled
```

## Interim hardening (15 SP6/SP7)

- Plan SLES 16 adoption as the PQC path for TLS; track SUSE maintenance updates, since SUSE delivers PQC "through maintenance updates" as well as new releases.
- TLS 1.3 only where peers allow; hybrid groups are TLS 1.3-only.
- AES-256 for LUKS2 and bulk ciphers; shorten certificate lifetimes and automate renewal.
- Exclude private keys from long-retained Btrfs snapshots or encrypt them; retained snapshots extend key exposure.
- Inventory per host: SP level, crypto policy, FIPS state, oqs-provider use, per-service cipher/KEX overrides.

## Gaps and roadmap

- Corrected 2026-12-05: the SLES 16.0 release notes (section 5.15) state the system-wide crypto policies enable PQC SSH key exchange (`mlkem768x25519-sha256`, `sntrup761x25519-sha512`) by default; SUSE's end-2025 blog said OpenSSH 10 was not shipped. OpenSSH version on SLES 16 is not stated in the release notes.
- No published PQC RPM signing key or PQ Secure Boot chain [UNVERIFIED].
- No published FIPS 140-3 PQC validation date.

## Sources

- https://www.suse.com/c/suse-state-of-and-strategy-for-post-quantum-cryptography-at-the-end-of-2025 (fetched 2026-12-04)
- https://www.suse.com/c/what-is-new-in-suse-linux-enterprise-server-16-0 (located via search 2026-12-04; not fetched, fetch budget exhausted)
- https://documentation.suse.com/releasenotes/sles/html/releasenotes_sles_16.0/ (fetched 2026-12-05; sections 5.15 SSH PQC KEX, 5.65 FIPS)
- https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final (standards; not re-fetched in this pass)
