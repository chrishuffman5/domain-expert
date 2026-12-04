# Arista EOS Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-search and web-fetch budgets were exhausted before any Arista source could be retrieved. No Arista PQC statement was located in this pass, which is not the same as Arista having none. Re-check the EOS release notes and the EOS User Manual (Security / SSH / MACsec chapters) before relying on the status lines below.

## Quantum exposure inventory

| EOS function | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| SSH management (CLI, SCP, NETCONF over SSH) | ECDH/DH key exchange; RSA/ECDSA/Ed25519 host keys | Key exchange is harvest-now-decrypt-later (HNDL) | **Urgent** |
| eAPI (`management api http-commands`, HTTPS) | TLS key exchange; certificates | HNDL; eAPI calls carry configs and credentials | **Urgent** |
| gNMI/gNOI/gRPC (`management api gnmi`), TerminAttr streaming to CloudVision | TLS / mTLS | HNDL on telemetry and config pushes | **Urgent** |
| CloudVision (CVP/CVaaS) onboarding and device certificates | X.509 (mTLS) | Forgery later | Medium |
| MACsec (MKA with static CAK, or 802.1X-derived) | Symmetric data plane; static CAK symmetric | Static CAK: Grover only | Low/medium |
| IPsec/TunnelSec (platform-dependent) | IKEv2 DH/ECDH | HNDL | **Urgent** where used |
| Routing protocol auth (BGP MD5/TCP-AO, OSPF/IS-IS HMAC), VRRP | Symmetric | Not exposed to Shor | Low |
| EOS image signing / Secure Boot (Aboot) | Vendor signatures | Forgery later; hardware-bound | Vendor-owned |

## Vendor PQC status (as of 2026-12-04)

| Capability | Status |
|---|---|
| PQ hybrid SSH KEX (`mlkem768x25519-sha256`, `sntrup761x25519-sha512`) | Not confirmed in Arista documentation. EOS is Linux-based and its SSH server is OpenSSH-derived [UNVERIFIED], so offered KEX depends on the bundled OpenSSH version |
| Hybrid ML-KEM TLS for eAPI / gNMI | Not confirmed [UNVERIFIED] |
| ML-KEM in IKEv2 / RFC 8784 PPK | Not confirmed [UNVERIFIED] |
| ML-DSA / LMS image signing, PQ Secure Boot | Not confirmed [UNVERIFIED] |
| Published PQC roadmap | None located in this pass [UNVERIFIED] |

## Configuration

Because the platform status is unconfirmed, start by measuring what the device actually offers.

- Always test the SSH server offer (Verification below) after every EOS upgrade. If a PQ hybrid appears, never remove it with a hand-pinned list. EOS exposes SSH algorithm selection under `management ssh` (cipher, key-exchange, MAC lists) [UNVERIFIED keyword spelling]; keep any PQ hybrid first and a classical fallback after it.
- Manage EOS through a PQ-capable jump host (OpenSSH 10.0 defaults to `mlkem768x25519-sha256`) in the management VRF so the long-haul leg is hybrid.
- Point eAPI and gNMI clients (AVD/Ansible, collectors) at the device only over the management VRF; run clients on OpenSSL 3.5+ or Go 1.24+ so they negotiate hybrid as soon as EOS offers it.
- CloudVision as a service: the device-to-CVaaS TLS leg is decided by EOS TerminAttr and the CVaaS front end; ask Arista for its PQ status before treating it as protected [UNVERIFIED].
- MACsec: 256-bit cipher (`aes256-gcm-xpn`) and a high-entropy static CAK with key rotation on DCI and core links. A static CAK has no public-key exchange to harvest. [UNVERIFIED cipher keyword spelling]

## Verification

```
show management ssh
show management api http-commands
show management api gnmi
show mac security
bash openssl version ; bash ssh -V          # library versions inside EOS (Linux shell)
```

From a management client:

```
ssh -vv admin@<switch> 2>&1 | grep 'kex: algorithm'
nmap -p22 --script ssh2-enum-algos <switch>
openssl s_client -connect <switch>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
openssl s_client -connect <switch>:6030 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
```

Port 6030 is the common gNMI port in Arista examples; use whatever `management api gnmi` shows. The `openssl` checks need an OpenSSL 3.5+ client.

## Interim hardening

- SSHv2 only, strongest classical KEX, AES-256-GCM/ChaCha20 ciphers, ECDSA P-384/Ed25519 or RSA 3072+ host keys.
- eAPI over HTTPS only (no HTTP, no unix-socket exposure beyond on-box use), TLS 1.2+ with an SSL profile restricted to AEAD ciphers; TLS 1.3 where supported.
- gNMI with TLS (never plaintext `transport grpc` without a TLS profile on production), mutual TLS for collectors.
- Encrypt DCI with MACsec, or with PQ-capable IPsec on an edge router or firewall (see the `ipsec` skill).
- Inventory EOS versions, management protocols and CloudVision connectivity so upgrades can be targeted once Arista publishes PQ support.

## Gaps and roadmap

- No Arista PQC documentation or roadmap located in this pass. [UNVERIFIED]
- Ask Arista TAC/account team for: bundled OpenSSH/OpenSSL versions per EOS train, PQ KEX availability, gNMI TLS stack (Go version), image-signing roadmap.

## Sources

- No Arista source could be fetched in this pass (budget exhausted). Start at the EOS User Manual and release notes on arista.com.
- https://www.openssh.com/releasenotes.html (OpenSSH 10.0 default `mlkem768x25519-sha256`; fact verified by an earlier pass of this project, URL not fetched here)
- https://csrc.nist.gov/pubs/fips/203/final (NIST)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0: networking equipment support and prefer by 2026, exclusive by 2030)
