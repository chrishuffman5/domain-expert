# Rocky Linux / AlmaLinux Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation (signing keys: 2026-12-25 against current container images). Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Rocky Linux and AlmaLinux rebuild RHEL sources, so their PQC behavior is RHEL's: same OpenSSL/GnuTLS/NSS/OpenSSH packages, same `update-crypto-policies` policies and subpolicies. This file covers what is specific to the rebuilds; for the full algorithm matrix, FIPS caveats and roadmap use the `rhel` skill's PQC reference, which this file deliberately does not duplicate.

## Quantum exposure inventory

Same surfaces as RHEL, plus two rebuild-specific ones:

| Surface | Threat | Priority |
|---|---|---|
| TLS (OpenSSL, GnuTLS, NSS, Go) and SSH key exchange | Harvest-now-decrypt-later (HNDL) | Urgent |
| IPsec (libreswan IKEv2) | HNDL | Urgent |
| TLS/SSH certificates and host keys | Forgery later | Medium |
| **Distro package signing keys** (`RPM-GPG-KEY-Rocky-*`, `RPM-GPG-KEY-AlmaLinux-*`), separate from Red Hat's keys | Forgery of long-lived repo trust | Medium-high |
| **Secure Boot shims** signed independently via Microsoft for each rebuild | Forgery of boot trust | High impact, vendor/Microsoft-controlled |

## Vendor PQC status by version

| Release | Status |
|---|---|
| 8.x | No PQC (inherits RHEL 8: OpenSSL 1.1.1). Interim hardening only |
| 9.0 - 9.6 | No PQC in system crypto libraries (inherits RHEL 9) |
| 9.7 | Inherits RHEL 9.7: OpenSSL 3.5 with opt-in `DEFAULT:PQ`; no ML-KEM in OpenSSH. AlmaLinux 9.7 release notes confirm OpenSSL 3.5 (ML-KEM, ML-DSA, SLH-DSA) and the `PQ` subpolicy. Rocky 9.7 parity assumed from source inheritance [UNVERIFIED for Rocky] |
| 10.0 | Inherits RHEL 10.0 Technology Preview (`crypto-policies-pq-preview`, `DEFAULT:TEST-PQ`, `oqsprovider` for ML-DSA). Pre-standard formats |
| 10.1+ | AlmaLinux 10.1 release notes list "OpenSSL 3.5 with ML-KEM, ML-DSA, and SLH-DSA post-quantum algorithms" and "RPMv6 signatures". Rocky Linux 10.1 notes: "now prioritizes post-quantum over classical algorithms in OpenSSL" and enables PQ algorithms in more libraries and policies including GnuTLS. Hybrid ML-KEM on by default for TLS 1.3 and SSH as in RHEL 10.1 |

**FIPS.** Red Hat's FIPS 140-3 certificates do not apply to the rebuilds; check each project's own status per release (AlmaLinux 9.7 removed Red Hat's `openssl-fips-provider` package of FIPS-certified binaries), and the PQC primitives are not in the OpenSSL `fips` provider in RHEL 10.1+ sources, so no rebuild FIPS certificate covers ML-KEM/ML-DSA [UNVERIFIED for rebuild-specific certificates]. In FIPS mode only `SecP256r1MLKEM768` and `SecP384r1MLKEM1024` hybrids work (RHEL behavior).

**Package signing.** Red Hat dual-signs some RHEL 10.1 RPMs with RSA plus a hybrid ML-DSA-87+Ed448 v6 signature. Rocky and AlmaLinux re-sign packages with their own keys. Rocky ships a v6 ML-DSA-87+Ed448 key next to its RSA key: `RPM-GPG-KEY-PQC-Rocky-9` on 9.9, a second key inside `RPM-GPG-KEY-Rocky-10` on 10.3. Which packages carry PQC signatures is [UNVERIFIED]. In FIPS mode, leave the DNF PQC signature plugin disabled: ML-DSA-87 signed packages fail to install (Rocky 9.9 release notes). The AlmaLinux 9.9 and 10.3 images ship only the single per-major key file.

## Configuration

Identical to RHEL; the commands and names below are Red Hat's:

```bash
cat /etc/rocky-release /etc/almalinux-release 2>/dev/null   # minor release drives PQC
update-crypto-policies --show
grep -E 'MLKEM|MLDSA|KEM-ECDH' /etc/crypto-policies/state/CURRENT.pol   # 10.1+: non-empty

# 9.7 opt-in
update-crypto-policies --set DEFAULT:PQ && reboot
# 10.1+ opt-out only for a proven interop break
update-crypto-policies --set DEFAULT:NO-PQ && reboot
```

- Always upgrade 10.0 to 10.1+ rather than running TEST-PQ in production; 10.0 PQC is Technology Preview with non-interoperable names.
- Never mix Rocky/Alma and RHEL repos to chase a newer OpenSSL; signature and dependency conflicts follow, and PQC arrives with the matching minor anyway.
- AlmaLinux x86_64-v2 builds use the same crypto stack as the v3 builds [UNVERIFIED]; confirm with the verification commands below.

## Verification

```bash
openssl version                                   # 3.5.x on 9.7 / 10.1+
openssl list -kem-algorithms | grep -i ML-KEM
openssl s_client -connect host:443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>&1 | grep -i 'group'
ssh -Q kex | grep mlkem
ssh -v user@host exit 2>&1 | grep 'kex: algorithm'
rpm -qa gpg-pubkey --qf '%{NAME}-%{VERSION}-%{RELEASE}\t%{SUMMARY}\n'   # signing key types in use
```

## Interim hardening (8.x, 9.0-9.6, FIPS-strict)

- Plan the minor/major upgrade (ELevate for 8 to 9 to 10) as the real PQC fix; no supported PQC backport exists for 8.
- Restrict to TLS 1.3 where peers allow; ML-KEM hybrids are TLS 1.3-only.
- Terminate external TLS on a 10.1+ proxy in front of legacy hosts.
- Use AES-256 for LUKS and bulk encryption; shorten certificate lifetimes and automate renewal.
- Inventory per host: distro, minor release, crypto policy, FIPS state, hand-set cipher/KEX overrides.

## Gaps and roadmap

- All RHEL gaps apply (FIPS validation of PQC primitives pending, no ML-DSA SSH authentication, libreswan PQ re-keying, Secure Boot chain); see the `rhel` skill.
- Rebuild-specific: no PQC package signing key was found for AlmaLinux, and no PQ-signed shims for either project [UNVERIFIED].
- Lag: rebuild minor releases ship days to weeks after RHEL, so PQC defaults arrive correspondingly later.

## Sources

- https://almalinux.org/blog/2025-11-24-almalinux_101_release/ (fetched 2026-12-04)
- https://access.redhat.com/security/pqc/rhel (fetched 2026-12-04)
- https://www.redhat.com/en/blog/whats-new-post-quantum-cryptography-rhel-101 (fetched 2026-12-04)
- https://www.redhat.com/en/blog/post-quantum-cryptography-red-hat-enterprise-linux-10 (fetched 2026-12-04)
- https://access.redhat.com/node/7119430 , "Interoperability of RHEL 10 post-quantum cryptography" (fetched 2026-12-04)
- https://rockylinux.org/news/rocky-linux-10-1-ga-release (fetched 2026-12-05)
- https://wiki.almalinux.org/release-notes/9.7.html (fetched 2026-12-05)
