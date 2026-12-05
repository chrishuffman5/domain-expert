# Pure Storage FlashArray / FlashBlade: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web budget ran out during this pass, and no Pure Storage PQC page could be searched or fetched. Do not read the absence of a vendor statement here as proof that Pure has none. Check the Purity release notes and the Pure Storage security/trust pages.

## Quantum exposure inventory

| Surface | Crypto used | Quantum risk | Priority |
|---|---|---|---|
| Async replication, ActiveDR, ActiveCluster (replication links between arrays) | TCP replication. Optional in-flight encryption depends on the Purity release [UNVERIFIED] | If unencrypted: exposed today. If TLS-encrypted with classical ECDHE: harvest-now-decrypt-later (HNDL) | Urgent |
| External key manager via KMIP (where configured) | mTLS to the KMS (RSA/ECDSA, ECDHE) | HNDL on the key-encryption key fetched over KMIP | High |
| Purity GUI / REST API (HTTPS), Purity CLI over SSH | TLS and SSH key exchange | HNDL on API tokens, credentials, config | Medium |
| Pure1 phone-home / cloud management | Outbound HTTPS | HNDL on telemetry and support data | Medium |
| FlashBlade S3/NFS/SMB endpoints | TLS (S3); Kerberos/SMB 3 encryption | HNDL on S3 TLS; Kerberos/SMB AES is symmetric | High (S3) |
| Data at rest (always-on D@RE) | AES-256 | Not quantum-vulnerable | None |
| Purity software/firmware signing, array certificates | RSA/ECDSA | Forgery later; long-lived signing roots matter | Medium |

## Vendor PQC status

- No PQC statement (support, roadmap, or hybrid ML-KEM) for Purity//FA or Purity//FB was found in a search of Pure Storage sites, including the blog, Pure Community, and release announcements, as of 2026-12-05. Pure's "How to Generate a CSR" blog (2025-06-01, updated 2026-03-02) discusses ML-KEM only in general terms. For Pure products it lists AES-256, FIPS 140-2, and TLS 1.2+ (fetched 2026-12-05).
- No ML-DSA certificate support was found [UNVERIFIED].
- Pure's FlashArray white paper cites FIPS 140-2 certificate #2467 (© 2018). It predates FIPS 203/204, so it covers classical algorithms only. D@RE keys are wrapped with AES-256 key wrap (symmetric), not RSA (white paper, fetched 2026-12-05).

## Configuration

No PQ setting can be documented without a vendor source. Do these instead:

- Check the array's TLS configuration and certificates (`purecert list`) and the SSH configuration through the Purity CLI/REST. Restrict to TLS 1.3 where Purity allows it [UNVERIFIED: option names vary by release].
- Turn on replication encryption if your Purity release offers it. Otherwise, carry replication across a PQ-capable IPsec tunnel (IKEv2 with ML-KEM, RFC 9370) between sites.
- Manage arrays through an access path you control, such as a bastion host whose SSH and TLS clients are PQ-capable (OpenSSH 10.0+, OpenSSL 3.5+). The client cannot force PQ, but it will negotiate PQ as soon as the array offers it.

## Verification

```bash
openssl s_client -connect <array-mgmt>:443 -groups X25519MLKEM768 -brief </dev/null
# Handshake failure = the management TLS does not offer hybrid ML-KEM.
ssh -vv pureuser@<array-mgmt> exit 2>&1 | grep 'kex: algorithm'
# FlashBlade S3 data VIP
openssl s_client -connect <fb-data-vip>:443 -groups X25519MLKEM768 -brief </dev/null
```

For replication and KMIP, capture the handshake and read the ServerHello `key_share` group (0x11EC = X25519MLKEM768).

## Interim hardening

- Never send replication over untrusted networks unencrypted. Encrypt it natively or in an IPsec tunnel.
- Put KMIP and management interfaces on an isolated management network. Use short-lived certificates and rotate them.
- Use SafeMode and the always-on AES-256 D@RE. At-rest data is already quantum-resistant.
- Ask Pure for its PQC roadmap during Evergreen controller-upgrade planning. Record the answer in your crypto inventory.

## Gaps and roadmap

- No vendor PQC roadmap was found on public Pure Storage sites as of 2026-12-05. Purity release notes and the trust center sit behind a login and were not checked [UNVERIFIED].

## Sources

- Pure Storage, FlashArray Data Security and Compliance white paper: https://www.everpuredata.com/content/dam/pdf/en/white-papers/wp-flasharray-data-security-and-compliance.pdf (fetched 2026-12-05)
- Pure Storage blog, "How to Generate a CSR" (the blog.purestorage.com URL now redirects to blog.everpuredata.com): https://blog.everpuredata.com/purely-educational/how-to-generate-a-csr/ (fetched 2026-12-05)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
- NIST IR 8547 (quantum-vulnerable algorithms deprecated 2030, disallowed 2035): https://csrc.nist.gov/pubs/ir/8547/ipd (standard; not fetched in this pass)
- RFC 9370 (multiple key exchanges in IKEv2): https://www.rfc-editor.org/rfc/rfc9370 (standard; not fetched in this pass)
- OpenSSH release notes (10.0 default `mlkem768x25519-sha256`): https://www.openssh.com/releasenotes.html (not fetched in this pass; verified by a sibling pass)
