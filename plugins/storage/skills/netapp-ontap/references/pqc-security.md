# NetApp ONTAP: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

This file is the single place for ONTAP PQC detail. `references/versions/9.18.md` points here.

## Quantum exposure inventory

| Surface | Crypto used | Quantum risk | Priority |
|---|---|---|---|
| SnapMirror / SnapVault over cluster peering (intercluster LIFs) | Cluster peer encryption `tls-psk` (TLS with a pre-shared key derived from the peering passphrase) | A PSK is symmetric. If the PSK is mixed into the handshake, recorded traffic stays protected even after (EC)DHE falls. Its strength depends on passphrase entropy and secrecy [UNVERIFIED: exact TLS mode] | Medium |
| External key manager (KMIP) for NVE/NAE/NSE | mTLS to KMIP servers (RSA/ECDSA certificates, ECDHE) | Harvest-now-decrypt-later (HNDL) on the key-encryption keys retrieved over KMIP. A recorded session later exposes the volume keys | High |
| Management: System Manager / REST API (HTTPS), ONTAP CLI over SSH | TLS and SSH key exchange | HNDL on credentials and config | Medium |
| SMB 3.x encryption, NFS Kerberos (`krb5p`) | Kerberos session keys (symmetric). SMB 3.1.1 uses AES-GCM/CCM | Not Shor-exposed. Check the AES key length | Low |
| S3 protocol on ONTAP (9.12.1+), StorageGRID | TLS | HNDL on object data | High |
| IPsec (data LIFs, 9.8+) | IKE with PSK or certificates | HNDL if IKE uses classical DH only | Medium |
| Cluster back-end interconnect, HA pair traffic | Optional TLS encryption from 9.18.1 ("ONTAP backend cluster network encryption", "ONTAP HA traffic network encryption") | Classical TLS is HNDL-exposed if an attacker can tap the back-end network (physically local) | Low |
| Data at rest (NVE/NAE/NSE) | AES-256 (XTS) | Not quantum-vulnerable | None |
| Image/firmware signing, CA certificates | RSA/ECDSA | Forgery later; long-lived roots matter | Medium |

## Vendor PQC status

- **ONTAP 9.18.1:** "ONTAP 9.18.1 introduces support for the ML-KEM, ML-DSA, and SLH-DSA post-quantum computing cryptographic algorithms" for SSL (the release notes call the feature "OpenSSL PQC algorithms"). They are "only available when FIPS is disabled and the peer supports them" (FIPS SSL mode is disabled by default). NetApp KB: PQC "can be negotiated bidirectionally in both server and client in all the features which use TLS configuration" when FIPS is disabled and the peer supports it. Sources: ONTAP FIPS page and 9.18.1 What's new (fetched 2026-12-05); NetApp KB (fetched 2026-12-05).
- **Not documented:** the exact TLS group names (for example, whether X25519MLKEM768 is offered first), any SSH key-exchange change, and a PQ-specific enable/disable switch. No such fields appear in `security config show` in the docs. Verify by handshake (see Verification).
- **ONTAP 9.16.1 and earlier:** no PQC feature appears in NetApp release notes or the FIPS page, which dates PQC support to 9.18.1. Treat these releases as classical. Do not cite 9.16.1 as PQ-capable.
- **FIPS:** PQC and FIPS mode are mutually exclusive on 9.18.1. Enabling `-is-fips-enabled true` turns PQC off. No ML-KEM/ML-DSA FIPS 140 validation for ONTAP was found as of 2026-12-05.
- **PQC certificates (ML-DSA):** ML-DSA and SLH-DSA are listed as supported algorithms. No NetApp documentation was found on issuing or installing ML-DSA certificates with `security certificate` [UNVERIFIED: certificate-level ML-DSA support].

## Configuration

On 9.18.1, PQC algorithms are negotiated for TLS when SSL FIPS mode is disabled and the peer supports them. NetApp documents no separate PQ option, so the main decision is FIPS versus PQC. Inspect and tighten the knobs below.

```text
security config show                                         # FIPS mode, supported protocols, cipher suites
security config modify -interface SSL -supported-protocols TLSv1.3,TLSv1.2
security config modify -interface SSL -is-fips-enabled false # 9.18.1: PQC algorithms are available only with FIPS disabled
security ssh show                                            # key-exchange algorithms per SVM
security ssh modify -vserver <admin-svm> -key-exchange-algorithms <list>
cluster peer show -instance                                  # Encryption Protocol: tls-psk
cluster peer modify -cluster <peer> -encryption-protocol-proposed tls-psk
security key-manager external show-status                    # KMIP server reachability
vserver cifs security modify -vserver <svm> -is-smb-encryption-required true
```

- Enabling FIPS mode on 9.18.1 removes the PQC algorithms. Choose deliberately: FIPS 140 compliance or PQ key exchange, not both, until NetApp ships a validated PQ module. Check `security config show` after every change.
- For SSH, use only KEX names that `security ssh modify` lists as valid on your release. NetApp's PQC note covers SSL only, so do not assume an ML-KEM SSH KEX. Do not copy OpenSSH 10 names blindly.

## Verification

```bash
# Management HTTPS from an OpenSSL 3.5+ client
openssl s_client -connect <cluster-mgmt-lif>:443 -groups X25519MLKEM768 -brief </dev/null
# Handshake failure = this interface does not offer hybrid ML-KEM on your release.
ssh -vv admin@<cluster-mgmt-lif> exit 2>&1 | grep 'kex: algorithm'
```

KMIP and intercluster traffic cannot be probed with `s_client` easily. Packet-capture the handshake (`network tcpdump start` on the LIF, or a SPAN port) and read the ServerHello `key_share` group (0x11EC = X25519MLKEM768).

## Interim hardening

- Encrypt every cluster peer relationship (`tls-psk`) with a long, random passphrase. Rotate the passphrase.
- Put KMIP traffic on a dedicated, non-routed management network. Prefer the Onboard Key Manager when the threat model includes WAN capture of KMIP sessions, or tunnel KMIP over PQ-capable IPsec.
- Require SMB 3.x encryption and NFS `krb5p` for sensitive shares, with AES-256 Kerberos enctypes.
- Use TLS 1.3 on management interfaces, keep certificate lifetimes short, and maintain a crypto inventory (`security certificate show`).
- Use ONTAP IPsec, or an external PQ-capable IPsec gateway, for SnapMirror across untrusted WANs.

## Gaps and roadmap

- The exact TLS groups (hybrid versus pure ML-KEM) and their order are not documented. Confirm them by handshake.
- PQC with FIPS mode on is not available in 9.18.1. No roadmap for a FIPS-validated PQ module was found.
- KMIP over PQ TLS depends on the KMS vendor (Thales, Entrust, Fortanix, and others). NetApp says PQC is negotiated in every TLS-based ONTAP feature only when the peer supports it (NetApp KB, fetched 2026-12-05), so both ends must support PQ groups.

## Sources

- NetApp, "Configure ONTAP network security using FIPS for all SSL connections" (PQC algorithms in 9.18.1, FIPS interaction): https://docs.netapp.com/us-en/ontap/networking/configure_network_security_using_federal_information_processing_standards_fips.html (fetched 2026-12-05)
- NetApp, "What's new in ONTAP 9.18.1" (OpenSSL PQC algorithms, backend cluster and HA network encryption): https://docs.netapp.com/us-en/ontap/release-notes/whats-new-9181.html (fetched 2026-12-05)
- NetApp KB, "Which ONTAP feature may support to apply PQC algorithms?": https://kb.netapp.com/on-prem/ontap/Ontap_OS/OS-KBs/Which_ONTAP_feature_may_support_to_apply_PQC_algorithms (fetched 2026-12-05)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
- NIST IR 8547 (transition timeline): https://csrc.nist.gov/pubs/ir/8547/ipd (standard; not fetched in this pass)
