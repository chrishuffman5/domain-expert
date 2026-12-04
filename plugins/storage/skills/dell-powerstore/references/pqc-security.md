# Dell PowerStore: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web budget ran out during this pass, and no Dell PowerStore PQC page could be searched or fetched. Do not read the absence of a vendor statement here as proof that Dell has none. Check the PowerStoreOS release notes and the PowerStore Security Configuration Guide.

## Quantum exposure inventory

| Surface | Crypto used | Quantum risk | Priority |
|---|---|---|---|
| Native async replication and Metro Volume/Metro File (IP) | Replication over TCP. Whether it is encrypted in flight depends on the release [UNVERIFIED] | Unencrypted: exposed now. Classical TLS: harvest-now-decrypt-later (HNDL) | Urgent |
| External key manager via KMIP | mTLS to the KMS (RSA/ECDSA, ECDHE) | HNDL on the key-encryption key that protects the D@RE keystore | High |
| PowerStore Manager / REST API (HTTPS), PSTCLI, service SSH | TLS and SSH key exchange | HNDL on credentials and config | Medium |
| SupportAssist / Secure Connect Gateway | Outbound TLS | HNDL on support data and remote access sessions | Medium |
| Universal Storage Import (from Unity, VNX, and third-party arrays) | Management API TLS. Data path over iSCSI/FC | HNDL on management. iSCSI data is plaintext unless IPsec is used | Medium |
| File: SMB 3.x encryption, NFS Kerberos | Kerberos session keys (symmetric), AES | Not Shor-exposed | Low |
| D@RE (SED/controller, FIPS 140-2 per the skill) | AES-256 | Not quantum-vulnerable | None |
| PowerStoreOS image signing, appliance certificates | RSA/ECDSA | Forgery later | Medium |

## Vendor PQC status

- No Dell PowerStore PQC support, hybrid ML-KEM, or ML-DSA statement was confirmed in this pass [UNVERIFIED].
- D@RE is AES-256 with a FIPS 140-2 module (existing skill text). FIPS 140-3/PQC algorithm validation is [UNVERIFIED].
- Dell may publish a company-wide PQC roadmap. Look it up rather than inferring it [UNVERIFIED].

## Configuration

No PQ-specific setting can be documented without a vendor source. Apply what exists:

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
- Isolate the management, KMIP, and SupportAssist paths. Enforce TLS 1.2 at minimum, and TLS 1.3 where PowerStoreOS supports it [UNVERIFIED].
- D@RE AES-256 needs no PQ change. Focus on keys in transit (KMIP) and on replication.
- Add PQC to vendor roadmap reviews and RFPs. Ask for hybrid ML-KEM on KMIP, management, and replication.

## Gaps and roadmap

- PowerStoreOS PQ roadmap is unknown [UNVERIFIED].

## Sources

- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
- NIST IR 8547: https://csrc.nist.gov/pubs/ir/8547/ipd (standard; not fetched in this pass)
- RFC 9370: https://www.rfc-editor.org/rfc/rfc9370 (standard; not fetched in this pass)
- OpenSSH release notes: https://www.openssh.com/releasenotes.html (not fetched in this pass; verified by a sibling pass)
