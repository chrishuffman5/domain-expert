# HPE Alletra: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web budget ran out during this pass, and no HPE Alletra PQC page could be searched or fetched. Do not read the absence of a vendor statement here as proof that HPE has none. Check the HPE Alletra OS release notes, HPE security bulletins, and the HPE GreenLake trust documentation.

## Quantum exposure inventory

| Surface | Crypto used | Quantum risk | Priority |
|---|---|---|---|
| Replication: Remote Copy / Active Peer Persistence (9000, MP B10000), Nimble-based replication (5000/6000) | IP replication. Whether in-flight encryption is available depends on the platform and release [UNVERIFIED] | Unencrypted: exposed now. Classical TLS: harvest-now-decrypt-later (HNDL) | Urgent |
| External key manager via KMIP (encryption with SEDs on 9000/MP, software encryption on 5000/6000) | mTLS (RSA/ECDSA, ECDHE) | HNDL on the key-encryption key | High |
| GreenLake / Data Services Cloud Console, InfoSight telemetry | Outbound HTTPS from the array to HPE cloud | HNDL on management and telemetry | Medium |
| Array CLI (SSH), local web UI and REST (HTTPS), CSI driver to array API | SSH and TLS key exchange | HNDL on credentials and config | Medium |
| MP X10000 S3 endpoint | TLS | HNDL on object data | High |
| Data at rest | AES-256 (SED or software) | Not quantum-vulnerable | None |
| Firmware/OS signing, array certificates | RSA/ECDSA | Forgery later | Medium |

## Vendor PQC status

- No HPE Alletra PQC, hybrid ML-KEM, or ML-DSA statement was found in a search of hpe.com and support.hpe.com as of 2026-12-05. The results were data-at-rest encryption docs only (located via search 2026-12-05, not fetched).
- HPE's MP B10000 security document (fetched 2026-12-05) requires TLS 1.2 or 1.3 for all TLS traffic, uses KMIP over TLS to the EKM, and does not describe Remote Copy encryption. It does not mention PQC.
- B10000 is GreenLake-managed, so the cloud control-plane TLS is decided by HPE's cloud front end, not by the array. Its PQ status is [UNVERIFIED].

## Configuration

No PQ-specific setting can be documented without a vendor source. Apply what exists:

- Configure KMIP with CA-signed, short-lived client certificates. Keep the KMS on a release able to negotiate hybrid ML-KEM, so sessions upgrade once the array offers it.
- Encrypt replication natively if the platform supports it. Otherwise use a PQ-capable IPsec tunnel between sites (IKEv2 with ML-KEM, RFC 9370).
- Run the CSI driver, Ansible, and other automation from hosts with OpenSSL 3.5+ / Go 1.24+ runtimes. The HPE CSI driver is written in Go, so it offers `X25519MLKEM768` only if its go.mod `go` line is 1.24 or later. The master go.mod declares `go 1.26.0` (https://github.com/hpe-storage/csi-driver/blob/master/go.mod, checked 2026-12-05), so current builds qualify. Older released images may predate this, so check the image's build info.

## Verification

```bash
openssl s_client -connect <array-mgmt>:443 -groups X25519MLKEM768 -brief </dev/null
openssl s_client -connect <x10000-s3>:443 -groups X25519MLKEM768 -brief </dev/null
ssh -vv <user>@<array-mgmt> exit 2>&1 | grep 'kex: algorithm'
```

A handshake failure on the hybrid-group test means hybrid ML-KEM is not offered. For replication and KMIP, capture the handshake and read the ServerHello `key_share` group.

## Interim hardening

- Encrypt all inter-site replication (natively or with IPsec/MACsec). Isolate the KMIP and management networks.
- Restrict outbound GreenLake/InfoSight traffic to documented endpoints through an egress proxy you control.
- At-rest AES-256 needs no PQ change.
- Raise PQC in GreenLake contract reviews. B10000 customers depend on HPE's roadmap for both the array and the control plane.

## Gaps and roadmap

- HPE Alletra PQ roadmap is unknown [UNVERIFIED].
- NIST IR 8547 deprecates quantum-vulnerable public-key algorithms in 2030 and disallows them in 2035. Ask HPE for dates covering KMIP, Remote Copy, and the GreenLake control plane.
- KMIP over PQ TLS also depends on the KMS vendor. Both ends must offer hybrid groups [UNVERIFIED].

## Sources

- HPE, MP B10000 security document: https://www.hpe.com/services/hpe/pdf/a00146015enw (fetched 2026-12-05)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
- NIST IR 8547: https://csrc.nist.gov/pubs/ir/8547/ipd (standard; not fetched in this pass)
- RFC 9370: https://www.rfc-editor.org/rfc/rfc9370 (standard; not fetched in this pass)
- Go 1.24 release notes (X25519MLKEM768 default; go.mod rule verified by a sibling pass): https://go.dev/doc/go1.24 (not fetched in this pass)
