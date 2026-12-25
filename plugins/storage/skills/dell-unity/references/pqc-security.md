# Dell Unity XT: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web budget ran out during this pass, and no Dell Unity PQC page could be searched or fetched. Unity XT AFA models reached end-of-sale on 2025-08-01; security support ends 2030-07-31 for AFA and 2033-01-31 for hybrid (see SKILL.md). Plan on Unity never gaining PQC. The response is migration and compensating controls.

## Quantum exposure inventory

| Surface | Crypto used | Quantum risk | Priority |
|---|---|---|---|
| Native async/sync replication (block and file, IP) | Replication over TCP. In-flight encryption not documented in this skill [UNVERIFIED] | Unencrypted: exposed now. Classical: harvest-now-decrypt-later (HNDL) | Urgent |
| External key manager via KMIP (D@RE) | mTLS (RSA/ECDSA, ECDHE) | HNDL on the keystore protection key | High |
| Unisphere / REST API (HTTPS), UEMCLI, service SSH | TLS 1.2 (TLS 1.0/1.1 disabled from OE 5.5), SSH | HNDL on credentials and config | Medium |
| SupportAssist / Secure Connect Gateway, MFT transfer channel (OE 5.4) | Outbound TLS | HNDL on support data | Medium |
| Cloud tiering (Cloud Tiering Appliance to Azure/AWS/ECS) | TLS to cloud object endpoints | HNDL. PQ depends on the tiering appliance's TLS stack and the cloud endpoint | Medium |
| SMB 3 encryption, NFS Kerberos | Symmetric (AES, Kerberos) | Not Shor-exposed | Low |
| D@RE (controller-based, licensed, enabled only at install per the Unity Best Practices Guide) | AES-256 [UNVERIFIED: cipher not stated in docs fetched 2026-12-05] | Not quantum-vulnerable (symmetric) | None |

## Vendor PQC status

- No PQC support or roadmap for Unity OE was confirmed in this pass [UNVERIFIED]. Given the end-of-sale status, assume none will arrive.
- OE 5.5 enforces TLS 1.2. TLS 1.3 support is [UNVERIFIED]. Without TLS 1.3, hybrid ML-KEM groups cannot be negotiated at all.

## Configuration

Unity has no PQ settings. Apply compensating controls:

- Disable TLS 1.0/1.1 (required before the OE 5.5 upgrade). Keep FIPS/STIG mode where your policy requires it (OE 5.4 recertification).
- Run replication between sites through a PQ-capable IPsec gateway (IKEv2 with ML-KEM, RFC 9370), or over dark fibre with MACsec.
- Keep KMIP on an isolated management segment. If the KMS supports it, shorten key lifetimes and rotate the KMIP client certificate often.
- Front Unisphere access with a bastion or jump host. That limits where management TLS sessions can be captured.

## Verification

```bash
openssl s_client -connect <unity-mgmt>:443 -tls1_3 -brief </dev/null   # is TLS 1.3 offered at all?
openssl s_client -connect <unity-mgmt>:443 -groups X25519MLKEM768 -brief </dev/null
uemcli -d <unity-mgmt> -u admin /sys/security show                      # security settings (FIPS, TLS)
```

The `uemcli` object path above may differ by OE release [UNVERIFIED].

## Interim hardening

- Prioritize migrating replication and KMIP-heavy systems to PowerStore with Universal Storage Import. Then apply the `dell-powerstore` PQC guidance.
- Until migration: encrypt all inter-site traffic in a tunnel, isolate management, and keep certificates short-lived.
- At-rest AES-256 D@RE needs no change.

## Gaps and roadmap

- No PQ roadmap is expected for an end-of-sale platform [UNVERIFIED].
- NIST IR 8547 deprecates quantum-vulnerable public-key algorithms in 2030 and disallows them in 2035. AFA security support ends 2030-07-31 and hybrid 2033-01-31, so retire Unity before relying on it for PQ-sensitive replication.
- KMIP over PQ TLS also depends on the KMS vendor. Both ends must offer hybrid groups [UNVERIFIED].

## Sources

- Dell InfoHub, "Dell Unity: Best Practices Guide" (OE 5.5, H15093.11; D@RE is controller-based, enabled only at install with license): https://www.dell.com/en-us/infohub/articles/dell-unity-best-practices-guide-1 (fetched 2026-12-05)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
- NIST IR 8547: https://csrc.nist.gov/pubs/ir/8547/ipd (standard; not fetched in this pass)
- RFC 9370: https://www.rfc-editor.org/rfc/rfc9370 (standard; not fetched in this pass)
- Dell end-of-life security support policy: https://www.dell.com/support/kbdoc/en-au/000208328/end-of-life-security-support-policy-for-converged-infrastructure-midrange-and-enterprise-storage-and-storage-networking-products
