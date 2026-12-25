# Dell PowerStore: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: Dell's PQC statements for PowerStore (PowerStoreOS 5.0 and 5.1) cover firmware signing and Fibre Channel in-flight encryption only. Management TLS, KMIP, SSH, and IP replication have no PQC statement.

## Quantum exposure inventory

| Surface | Crypto used | Quantum risk | Priority |
|---|---|---|---|
| Fibre Channel host and replication links (PowerStoreOS 5.1, Gen 3 32/64 Gb FC cards, EDIF-capable HBAs at both ends) | Hardware-encrypted sessions, AES-256, keys negotiated "using NIST-standardized post-quantum algorithms" (algorithm not named) | PQ-protected where both endpoints support EDIF | Covered if used |
| Native async replication and Metro Volume/Metro File (IP) | Replication over TCP. Dell documents mutual TLS for replication REST control requests only; no in-flight encryption of replicated data is described (Dell PowerStore: Cybersecurity, fetched 2026-12-05) | Unencrypted: exposed now. Classical TLS: harvest-now-decrypt-later (HNDL) | Urgent |
| External key manager via KMIP | mTLS to the KMS (RSA/ECDSA, ECDHE) | HNDL on the key-encryption key that protects the D@RE keystore | High |
| PowerStore Manager / REST API (HTTPS), PSTCLI, service SSH | TLS and SSH key exchange | HNDL on credentials and config | Medium |
| SupportAssist / Secure Connect Gateway | Outbound TLS | HNDL on support data and remote access sessions | Medium |
| Universal Storage Import (from Unity, VNX, and third-party arrays) | Management API TLS. Data path over iSCSI/FC | HNDL on management. iSCSI data is plaintext unless IPsec is used | Medium |
| File: SMB 3.x encryption, NFS Kerberos | Kerberos session keys (symmetric), AES | Not Shor-exposed | Low |
| D@RE (self-encrypting drives, FIPS 140-2; FIPS 140-3 Level 2 SEDs on Gen 3) | AES-256 [UNVERIFIED: cipher not named by Dell] | Not quantum-vulnerable | None |
| PowerStoreOS firmware signing (PQC-signed from 5.0, Gen 3 only), appliance certificates (RSA/ECDSA) | PQC signature on firmware (algorithm not named); classical certificates | Firmware covered from 5.0 on Gen 3. Certificates: forgery later | Low |

## Vendor PQC status

- **PowerStoreOS 5.0:** adds "Post-Quantum Cryptography (PQC) signed firmware" (Gen 3 only). The same release made the front end "Encrypted Data In-Flight (EDIF) capable", with the function to be enabled later (https://www.dell.com/en-us/infohub/articles/what-s-new-in-powerstoreos-5-0, fetched 2026-12-05).
- **PowerStoreOS 5.1 (Dell blog, 2026-10-27):** adds data-in-flight encryption for Fibre Channel, covering host-to-storage and replication links. Sessions use AES-256, with session keys negotiated "using NIST-standardized post-quantum algorithms". It requires PowerStore Gen 3 32/64 Gb FC cards and "compatible EDIF-capable Fibre Channel adapters at both endpoints". Dell says "Protection is always on, with no external key managers" (https://www.dell.com/en-us/blog/powerstore-advances-pqc-readiness-with-end-to-end-encryption/, fetched 2026-12-05). Dell does not name the algorithm (for example, ML-KEM-768) [UNVERIFIED: algorithm and parameter set].
- No PQC statement was found for management HTTPS/REST, SSH, KMIP, SupportAssist, or IP (iSCSI/NVMe-TCP/replication) paths as of 2026-12-05.
- D@RE uses FIPS 140-2 validated self-encrypting drives (FIPS 140-3 Level 2 SEDs on Gen 3 hardware); drive keys sit in an internal lockbox or behind an external KMIP KEK (PowerStoreOS 3.0+). Dell does not name the cipher; AES-256 is [UNVERIFIED] (https://www.dell.com/en-us/infohub/articles/dell-powerstore-cybersecurity-3, fetched 2026-12-05). Dell's PQC blog does not mention FIPS validation of the PQ algorithms [UNVERIFIED].

## Configuration

Dell documents no PQ setting. FC in-flight encryption on 5.1 is described as always on once both endpoints are EDIF-capable. Apply what exists:

- **Fibre Channel:** upgrade to PowerStoreOS 5.1 on Gen 3 32/64 Gb FC cards, and deploy EDIF-capable host HBAs. Without EDIF at both ends, FC traffic stays unencrypted.

- **TLS:** check the supported TLS versions and the certificate inventory in PowerStore Manager (Settings > Security). Import CA-signed certificates with short lifetimes.
- **KMIP:** keep the KMIP server on the management network. Make sure the KMS (for example, CipherTrust or Thales) is on a release that can negotiate hybrid groups, so the session goes PQ once PowerStoreOS offers it.
- **Replication:** if the release offers no in-flight encryption, run replication over a PQ-capable IPsec/VPN between sites (IKEv2 with ML-KEM, RFC 9370).
- **Management clients:** use OpenSSL 3.5+ / OpenSSH 10.0+ admin hosts and automation runners (Ansible, PowerShell modules, Terraform providers).

## Verification

```bash
openssl s_client -connect <powerstore-mgmt>:443 -groups X25519MLKEM768 -brief </dev/null
ssh -vv service@<powerstore-mgmt> exit 2>&1 | grep 'kex: algorithm'
```

A handshake failure on the `-groups X25519MLKEM768` test means hybrid ML-KEM is not offered. For KMIP and replication, capture the handshake and read the ServerHello `key_share` group.

## Interim hardening

- Encrypt replication links: natively, or with IPsec/MACsec on the inter-site path.
- Isolate the management, KMIP, and SupportAssist paths. Enforce TLS 1.2 at minimum; PowerStoreOS 4.2+ supports TLS 1.2 and 1.3 with 1.3 as the default (Dell PowerStore: Cybersecurity, fetched 2026-12-05).
- D@RE AES-256 needs no PQ change. Focus on keys in transit (KMIP) and on replication.
- Add PQC to vendor roadmap reviews and RFPs. Ask for hybrid ML-KEM on KMIP, management, and replication.

## Gaps and roadmap

- No PQ statement or roadmap was found for management TLS, KMIP, SSH, or IP replication as of 2026-12-05.
- The FC PQ algorithm is not named in Dell's public material.

## Sources

- Dell blog, "PowerStore Advances PQC Readiness with End-to-End Encryption" (2026-10-27): https://www.dell.com/en-us/blog/powerstore-advances-pqc-readiness-with-end-to-end-encryption/ (fetched 2026-12-05)
- Dell InfoHub, "What's New in PowerStoreOS 5.0": https://www.dell.com/en-us/infohub/articles/what-s-new-in-powerstoreos-5-0 (fetched 2026-12-05)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
- NIST IR 8547: https://csrc.nist.gov/pubs/ir/8547/ipd (standard; not fetched in this pass)
- RFC 9370: https://www.rfc-editor.org/rfc/rfc9370 (standard; not fetched in this pass)
- Dell InfoHub, "Dell PowerStore: Cybersecurity": https://www.dell.com/en-us/infohub/articles/dell-powerstore-cybersecurity-3 (fetched 2026-12-05)
- OpenSSH release notes: https://www.openssh.com/releasenotes.html (not fetched in this pass; verified by a sibling pass)
