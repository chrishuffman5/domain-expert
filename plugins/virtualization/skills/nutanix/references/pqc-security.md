# Nutanix AHV / AOS: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

> Research note: Nutanix documentation could not be fetched or searched in this pass (shared research budget exhausted). No Nutanix PQC statement or roadmap was located; vendor-specific claims below are marked [UNVERIFIED]. Re-check the Nutanix Security Guide and AOS release notes before relying on them.

## Quantum exposure inventory

| Surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| Prism Element / Prism Central UI and REST APIs (9440) | TLS key exchange | Harvest-now-decrypt-later (HNDL) of admin sessions, API credentials | High |
| Prism Central to Prism Element registration and control traffic | TLS | HNDL | High |
| Async / NearSync / Metro replication, Leap DR between sites | Replication transport; encryption availability and method [UNVERIFIED] | HNDL (or plaintext) of VM data crossing the WAN | Urgent across untrusted links |
| Data-at-rest encryption (software DARE or SEDs) | AES-256 data encryption | Not quantum-vulnerable | None |
| Key management: Native Key Manager (local) or external KMS over KMIP | KMIP mutual TLS to the KMS | HNDL of key-encryption-key exchange | Urgent with external KMS |
| CVM / AHV host SSH (`nutanix@cvm`, `allssh`) | OpenSSH KEX | HNDL of admin sessions | Medium |
| Cluster certificates (Prism), KMIP client certificates, software update signing | RSA/ECDSA signatures | Forgery later | Medium |
| Guest VMs | Guest OS stacks | Per guest | Per guest |

## Vendor PQC status

- No Nutanix PQC feature (ML-KEM key exchange, ML-DSA certificates) or published roadmap found as of 2026-12-04 [UNVERIFIED: research budget exhausted; absence not confirmed].
- CVM and AHV run a Nutanix-maintained Enterprise Linux base; their OpenSSL/OpenSSH versions decide what Prism and SSH can negotiate [UNVERIFIED version numbers]. Customers cannot replace these libraries.
- External KMS PQ support depends on the KMS vendor (e.g. HashiCorp Vault KMIP, Thales, Fortanix); see the `vault` skill for one example.

## Configuration

There is no customer-side PQC switch [UNVERIFIED]. Hardening that applies today:

```bash
# Inventory libraries on a CVM (read-only)
openssl version; ssh -V
# AOS security posture (SCMA): view and tighten settings [UNVERIFIED flag names; check ncli help]
ncli cluster get-cvm-security-config
ncli cluster get-hypervisor-security-config
# Data-at-rest encryption status
ncli data-at-rest-encryption get-status        # [UNVERIFIED subcommand spelling]
```

- Enable data-at-rest encryption (software or SED) so stored data is protected with AES-256; the remaining exposure is the KMIP TLS link and Prism/replication transport.
- With an external KMS, put KMIP on an isolated management network and choose a KMS whose KMIP endpoint will support hybrid ML-KEM TLS 1.3.
- Enforce cluster lockdown (key-based SSH only) and restrict Prism access to an admin network or bastion.

## Verification

```bash
# Prism Element / Central: negotiated group (OpenSSL 3.5+ client)
openssl s_client -connect prism.example.com:9440 -tls1_3 -groups X25519MLKEM768:X25519:P-256 </dev/null 2>&1 \
  | grep -E 'Protocol|Negotiated TLS1.3 group|Server Temp Key'

# CVM SSH KEX
ssh -v nutanix@cvm01 true 2>&1 | grep 'kex: algorithm'

# External KMS (KMIP 5696)
openssl s_client -connect kms.example.com:5696 -tls1_3 -groups X25519MLKEM768:X25519 </dev/null 2>&1 | grep -iE 'group|Temp Key'
```

Expect classical groups today; record the AOS/PC release if `X25519MLKEM768` ever appears.

## Interim hardening

- Always carry replication and Leap DR traffic between sites inside a PQC-capable VPN or IPsec tunnel (see the `ipsec` skill); never send it unencrypted over the WAN.
- Keep Prism, CVM, replication and KMIP traffic on dedicated networks; Flow microsegmentation can isolate admin paths.
- Require TLS 1.2+ (TLS 1.3 where offered) for Prism; replace self-signed Prism certificates with short-lived internal-CA certificates.
- Use AES-256 DARE everywhere and keep KMS master keys symmetric.
- Upgrade AOS/AHV/Prism Central on the supported cadence; PQC will arrive via platform library updates, not configuration.

## Gaps and roadmap

- No Nutanix PQC roadmap located [UNVERIFIED].
- Replication transport encryption method and PQ status [UNVERIFIED].
- KMIP client TLS stack and group list [UNVERIFIED].
- ML-DSA certificates for Prism or update signing: not announced [UNVERIFIED].

## Sources

- https://www.nutanix.com/products/security/encryption (fetched 2026-12-05: AES-256 software DARE, SED, dual encryption, native key manager or external EKM; no PQC or data-in-transit statement). portal.nutanix.com Security Guide pages are JavaScript-rendered and did not render for the fetcher; see `encryption.md`.
- https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final (NIST standards; not re-fetched)
- https://csrc.nist.gov/pubs/ir/8547/ipd (NIST IR 8547 transition timeline; not re-fetched)
