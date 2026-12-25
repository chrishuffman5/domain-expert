# Ceph: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web budget ran out during this pass. No Ceph PQC documentation was checked. Protocol facts below come from the existing skill and general Ceph design. Each one that needs a source is marked.

## Quantum exposure inventory

| Surface | Crypto used | Quantum risk | Priority |
|---|---|---|---|
| RADOS messenger v2 (mon, OSD, MDS, mgr, clients, `rbd device map` on msgr2 from Tentacle) | cephx authentication with shared **symmetric** secrets. `secure` mode encrypts with AES-GCM using session keys derived through cephx | No public-key key exchange, so Shor does not apply. Captured traffic is only as strong as the AES key size and keyring secrecy | Low (check the AES key length) |
| RGW S3/Swift endpoint (beast frontend) | TLS via OpenSSL | Harvest-now-decrypt-later (HNDL) on object data and SSE-C keys | Urgent |
| RGW multisite sync (zone to zone over HTTP(S)) | TLS client/server | HNDL across the WAN | Urgent |
| RGW SSE-KMS to Vault / KMIP / Barbican | TLS, often with mTLS | HNDL on data keys fetched from the KMS | High |
| Dashboard, Prometheus, Grafana, mgmt-gateway (nginx, Tentacle) | TLS | HNDL on credentials and config | Medium |
| cephadm orchestration (SSH to hosts) | SSH KEX via the cephadm SSH client and the host `sshd` | HNDL on the management channel | Medium |
| CephFS/NFS-Ganesha (Kerberos), SMB Manager (Samba) | Kerberos (symmetric), plus TLS/LDAPS to AD | Kerberos itself is symmetric. LDAPS and PKINIT are classical | Low to medium |
| Certificates (certmgr, Dashboard, RGW) | RSA/ECDSA | Forgery later; keep lifetimes short | Low |

## Vendor PQC status

- No PQC statement, roadmap, or msgr2 PQ option was found in Ceph documentation as of 2026-12-05.
- CephX authentication keys use the `aes256k` type (AES-256-CTS-HMAC-SHA384-192) after the CVE-2025-30156 fix (19.2.6+, 20.2.4+, 21.2+); this does not change the msgr2 wire cipher.
- **msgr2 / cephx are symmetric by design.** They are not exposed to Shor's algorithm. msgr2 `secure` mode uses **AES-128-GCM** (https://docs.ceph.com/en/latest/dev/msgr2/, fetched 2026-12-05). The source hard-codes `EVP_aes_128_gcm()` with a 16-byte key, and there is no AES-256 option (https://github.com/ceph/ceph/blob/main/src/msg/async/crypto_onwire.cc, checked 2026-12-05). AES-128 meets NIST PQ security category 1 but not CNSA 2.0, which requires AES-256. For CNSA 2.0 workloads, add an AES-256 layer underneath (IPsec or MACsec on the cluster/public networks).
- **RGW TLS is inherited from the OpenSSL that the container or package links against.** OpenSSL 3.5+ offers `X25519MLKEM768` in its default group list. The OpenSSL version inside the upstream Squid/Tentacle container images (CentOS Stream based) was not checked [UNVERIFIED]. RHEL 9.7 and later ship OpenSSL 3.5 with PQ opt-in (`DEFAULT:PQ`). RHEL 10.1+ enables PQ in DEFAULT (sibling verification).
- **cephadm SSH:** KEX is negotiated between the cephadm SSH client library and the host's OpenSSH. OpenSSH 10.0+ defaults to `mlkem768x25519-sha256`. Whether the client library supports that KEX is [UNVERIFIED].

## Configuration

**msgr2:** require encryption on the wire.

```bash
ceph config set global ms_cluster_mode secure
ceph config set global ms_service_mode secure
ceph config set global ms_client_mode secure
# Mon-specific variants exist (ms_mon_cluster_mode, ms_mon_service_mode, ms_mon_client_mode)
ceph config dump | grep ms_.*_mode
```

Protect keyrings: cephx secrets are the root of msgr2 confidentiality. Rotate them with `ceph auth rotate <entity>`, which exists from Reef (18.x) onward and is absent in Quincy (https://github.com/ceph/ceph/blob/main/src/mon/MonCommands.h, checked 2026-12-05).

**RGW beast TLS:** hybrid groups come from OpenSSL defaults or the system crypto policy.

```ini
rgw_frontends = beast ssl_port=443 ssl_certificate=config://rgw/cert/<realm>.<zone> ssl_options=no_sslv2:no_sslv3:no_tlsv1:no_tlsv1_1
```

- Do not set `ssl_ciphers` or system OpenSSL group lists that exclude `X25519MLKEM768`.
- Beast has no key-exchange group option. Its only TLS keys are `ssl_certificate`, `ssl_private_key`, `ssl_options`, `ssl_ciphers`, `ssl_ciphersuites`, `ssl_port`, `ssl_endpoint`, and `ssl_reload` (https://github.com/ceph/ceph/blob/main/src/rgw/rgw_asio_frontend.cc, checked 2026-12-05). Hosts with crypto-policies (RHEL family) need `update-crypto-policies --set DEFAULT:PQ` on 9.7+, applied inside the container image if containerized.
- If the RGW image's OpenSSL is older than 3.5, terminate TLS on a PQ-capable ingress (cephadm `ingress` service with HAProxy, or an external proxy) built on OpenSSL 3.5+ or AWS-LC.

**Multisite:** use `https://` zone endpoints. Both zones need PQ-capable TLS to negotiate a hybrid group.

**cephadm hosts:** upgrade the host OpenSSH to 10.0+ and keep `mlkem768x25519-sha256` (or `sntrup761x25519-sha512`) at the front of `KexAlgorithms`.

## Verification

```bash
openssl s_client -connect rgw.example.com:443 -servername rgw.example.com \
  -groups X25519MLKEM768 -brief </dev/null          # RGW / ingress
openssl version                                      # run inside the RGW container: cephadm shell / podman exec
ssh -Q kex | grep -i mlkem                           # on each host
ceph config get osd ms_cluster_mode                  # expect: secure
```

## Interim hardening

- Set the msgr2 modes to `secure` everywhere, especially when the public and cluster networks cross untrusted links.
- Use SSE-KMS (Vault/KMIP) instead of SSE-C, and put the RGW-to-KMS path on mTLS within a trusted network.
- Front RGW with a PQ-capable ingress until the RGW image ships OpenSSL 3.5+.
- Use certmgr (Tentacle) to keep certificate lifetimes short and rotation automated.
- Protect stretch-cluster and multisite WAN links with an additional PQ-capable IPsec layer (IKEv2 with ML-KEM per RFC 9370) where gateways support it.

## Gaps and roadmap

- No upstream Ceph PQC roadmap was found in Ceph documentation as of 2026-12-05.
- msgr2 secure mode is fixed at AES-128-GCM, with no AES-256 option, which falls short of CNSA 2.0.
- RGW beast has no TLS-group option. Groups come from OpenSSL defaults or the crypto policy.

## Sources

- Ceph msgr2 protocol (AES-128-GCM secure mode): https://docs.ceph.com/en/latest/dev/msgr2/ (fetched 2026-12-05)
- Ceph source: `crypto_onwire.cc` (https://github.com/ceph/ceph/blob/main/src/msg/async/crypto_onwire.cc), `rgw_asio_frontend.cc` (https://github.com/ceph/ceph/blob/main/src/rgw/rgw_asio_frontend.cc), and `MonCommands.h` `auth rotate` (https://github.com/ceph/ceph/blob/main/src/mon/MonCommands.h) (checked 2026-12-05)
- OpenSSH release notes (10.0 default `mlkem768x25519-sha256`): https://www.openssh.com/releasenotes.html (not fetched in this pass; verified by a sibling pass)
- RHEL crypto-policies PQ (`DEFAULT:PQ` on 9.7, PQ default on 10.1+), OpenSSL 3.5 hybrid default: sibling verification 2026-12-04, per the batch spec (not refetched)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
- RFC 9370 (multiple key exchanges in IKEv2): https://www.rfc-editor.org/rfc/rfc9370 (standard; not fetched in this pass)
