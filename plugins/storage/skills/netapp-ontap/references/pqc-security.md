# NetApp ONTAP: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web budget ran out during this pass, so the ONTAP 9.18.1 release notes could not be fetched. This file is the single place for ONTAP PQC detail. `references/versions/9.18.md` points here.

## Quantum exposure inventory

| Surface | Crypto used | Quantum risk | Priority |
|---|---|---|---|
| SnapMirror / SnapVault over cluster peering (intercluster LIFs) | Cluster peer encryption `tls-psk` (TLS with a pre-shared key derived from the peering passphrase) | A PSK is symmetric. If the PSK is mixed into the handshake, recorded traffic stays protected even after (EC)DHE falls. Its strength depends on passphrase entropy and secrecy [UNVERIFIED: exact TLS mode] | Medium |
| External key manager (KMIP) for NVE/NAE/NSE | mTLS to KMIP servers (RSA/ECDSA certificates, ECDHE) | Harvest-now-decrypt-later (HNDL) on the key-encryption keys retrieved over KMIP. A recorded session later exposes the volume keys | High |
| Management: System Manager / REST API (HTTPS), ONTAP CLI over SSH | TLS and SSH key exchange | HNDL on credentials and config | Medium |
| SMB 3.x encryption, NFS Kerberos (`krb5p`) | Kerberos session keys (symmetric). SMB 3.1.1 uses AES-GCM/CCM | Not Shor-exposed. Check the AES key length | Low |
| S3 protocol on ONTAP (9.12.1+), StorageGRID | TLS | HNDL on object data | High |
| IPsec (data LIFs, 9.8+) | IKE with PSK or certificates | HNDL if IKE uses classical DH only | Medium |
| Cluster back-end interconnect | mTLS from 9.18.1, per the existing skill text | Classical TLS is HNDL-exposed if an attacker can tap the back-end network (physically local) | Low |
| Data at rest (NVE/NAE/NSE) | AES-256 (XTS) | Not quantum-vulnerable | None |
| Image/firmware signing, CA certificates | RSA/ECDSA | Forgery later; long-lived roots matter | Medium |

## Vendor PQC status

- **ONTAP 9.18.1:** the existing skill states that 9.18.1 adds "post-quantum algorithm support for data-in-transit encryption" [UNVERIFIED: release notes not fetched in this pass]. Which interfaces this covers (management HTTPS, KMIP, cluster peering, S3, back-end mTLS), which algorithms (for example, hybrid ML-KEM groups), and whether they are on by default are all [UNVERIFIED]. Read the 9.18.1 "What's new: security" page before you advise a customer.
- **ONTAP 9.16.1:** the earlier "PQC preparation / groundwork" note in `versions/9.16.md` is not a customer-visible feature [UNVERIFIED]. Do not cite 9.16.1 as PQ-capable.
- **FIPS:** the ONTAP CryptoMod FIPS 140 validation covers classical algorithms. No ML-KEM/ML-DSA FIPS validation for ONTAP was found [UNVERIFIED].
- **PQC certificates (ML-DSA):** no ONTAP support was found [UNVERIFIED].

## Configuration

Inspect and tighten the knobs that ONTAP is known to expose. Then apply any PQ-specific option that the 9.18.1 documentation names. No PQ option names are given here because none could be verified.

```text
security config show                                         # FIPS mode, supported protocols, cipher suites
security config modify -interface SSL -supported-protocols TLSv1.3,TLSv1.2
security config modify -interface SSL -is-fips-enabled true  # requires a reboot; note that FIPS may limit groups
security ssh show                                            # key-exchange algorithms per SVM
security ssh modify -vserver <admin-svm> -key-exchange-algorithms <list>
cluster peer show -instance                                  # Encryption Protocol: tls-psk
cluster peer modify -cluster <peer> -encryption-protocol-proposed tls-psk
security key-manager external show-status                    # KMIP server reachability
vserver cifs security modify -vserver <svm> -is-smb-encryption-required true
```

- Never let FIPS mode or a hand-set cipher list silently remove hybrid groups once 9.18.1 provides them. Check `security config show` after every change.
- For SSH, use only KEX names that `security ssh modify` lists as valid on your release. Do not copy OpenSSH 10 names blindly.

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

- The 9.18.1 PQ feature scope, algorithms, and defaults are [UNVERIFIED]. Confirm them in the NetApp docs.
- KMIP over PQ TLS depends on the KMS vendor (Thales, Entrust, Fortanix, and others). Both ends must support hybrid groups [UNVERIFIED].

## Sources

- NetApp ONTAP 9.18.1 release notes / What's new: https://docs.netapp.com/us-en/ontap/release-notes/ (not fetched; budget exhausted). Verify the 9.18.1 PQ claims there.
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
- NIST IR 8547 (transition timeline): https://csrc.nist.gov/pubs/ir/8547/ipd (standard; not fetched in this pass)
