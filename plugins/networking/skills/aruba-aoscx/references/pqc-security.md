# HPE Aruba Networking AOS-CX Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-search and web-fetch budgets were exhausted before any HPE Aruba AOS-CX source could be retrieved. An earlier pass for the `clearpass` skill also found no HPE Aruba PQC statement. "Not found" here means not located in this pass; re-check the AOS-CX release notes and the AOS-CX Security Guide before relying on it.

## Quantum exposure inventory

| AOS-CX function | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| SSH server (CLI, SCP/SFTP firmware and config transfer) | ECDH/DH key exchange; RSA/ECDSA host keys | Key exchange is harvest-now-decrypt-later (HNDL) | **Urgent** |
| REST API / Web UI (HTTPS), NETCONF | TLS key exchange; device certificate | HNDL on configs and credentials | **Urgent** |
| Aruba Central / HPE GreenLake cloud connection | TLS / mTLS to the cloud | HNDL; decided by AOS-CX TLS stack and the Central front end | **Urgent** |
| RadSec / EAP-TLS to ClearPass | TLS | HNDL on RADIUS attributes and EAP-derived keys | Medium/high (see the `clearpass` skill) |
| MACsec (MKA, static CAK or 802.1X-derived) | Symmetric data plane; static CAK symmetric | Static CAK: Grover only | Low/medium |
| UBT / Dynamic Segmentation tunnels to gateways | GRE-based; protection depends on gateway configuration [UNVERIFIED] | Depends | Medium |
| VSX ISL/keepalive, routing protocol auth (OSPF/BGP MD5, keychains), NTP keys | Symmetric or none | Not exposed to Shor | Low |
| Firmware signing, Secure Boot / TPM | Vendor signatures, hardware root of trust | Forgery later; hardware-bound | Vendor-owned |

## Vendor PQC status (as of 2026-12-04)

| Capability | Status |
|---|---|
| PQ hybrid SSH KEX (`mlkem768x25519-sha256`, `sntrup761x25519-sha512`) | Not confirmed. AOS-CX is Linux-based; offered KEX depends on the bundled SSH server version [UNVERIFIED] |
| Hybrid ML-KEM TLS for REST/Web UI and Central | Not confirmed [UNVERIFIED] |
| ML-KEM / PPK for IPsec (where the platform terminates IPsec) | Not confirmed [UNVERIFIED] |
| PQ firmware signing / Secure Boot | Not confirmed [UNVERIFIED] |
| Published PQC roadmap for AOS-CX | None located [UNVERIFIED] |

## Configuration

- Measure first: check the SSH server's KEX offer and the HTTPS group after each firmware upgrade (see Verification).
- AOS-CX allows restricting SSH algorithms (cipher, MAC, key-exchange and host-key lists) [UNVERIFIED keyword spelling; check `ssh ?` in config context on your release]. If a PQ hybrid appears in the offer, keep it first with a classical fallback; never paste a classical-only key-exchange list from older hardening guides.
- Keep `ssh server vrf mgmt` and the HTTPS server bound to the management VRF only; reach them through a PQ-capable jump host (OpenSSH 10.0 defaults to `mlkem768x25519-sha256`).
- Run automation clients (Ansible `arubanetworks.aoscx`, pyaoscx, scripts calling `/rest/v10.xx`) on OpenSSL 3.5+ / Python linked against it, so they negotiate hybrid as soon as the switch offers it.
- MACsec on uplinks and VSX/DCI links: 256-bit cipher suite and a high-entropy static CAK with rotation. A static CAK has no public-key exchange to harvest.
- Move RADIUS to RadSec only once both ends are PQ-capable or keep the ClearPass path on a trusted segment; see the `clearpass` skill.

## Verification

```
show ssh server vrf mgmt
show running-config | include ssh
show crypto pki certificate
show mac security
```

From a management client:

```
ssh -vv admin@<switch> 2>&1 | grep 'kex: algorithm'
nmap -p22 --script ssh2-enum-algos <switch>
openssl s_client -connect <switch>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
```

The `openssl` check needs an OpenSSL 3.5+ client. A classical result (`X25519` or `P-256`) means the switch has no hybrid TLS on that release.

## Interim hardening

- Raise `ip ssh minimum-hostkey-size` from 2048 to 3072 or use ECDSA P-384 host keys.
- SSHv2 only, strongest classical KEX, AES-256-GCM or ChaCha20 ciphers.
- HTTPS with TLS 1.2+ (1.3 where offered) and a certificate from your enterprise CA with a short lifetime; disable HTTP.
- SNMPv3 with AES privacy; avoid SNMPv1/v2c.
- Inventory switch models, firmware trains, Central connectivity and MACsec use so upgrades can be targeted when HPE publishes PQ support.

## Gaps and roadmap

- No HPE Aruba PQC documentation or roadmap for AOS-CX located in this pass. [UNVERIFIED]
- Ask HPE for: bundled OpenSSH/OpenSSL versions per AOS-CX release, PQ KEX/TLS availability, Central's PQ posture, firmware-signing roadmap.

## Sources

- https://arubanetworking.hpe.com/techdocs/AOS-CX/10.16/PDF/security_5420-6200-6300-6400.pdf (AOS-CX 10.16 Security Guide; located via search 2026-12-05, not fetched: re-check markers here first)
- https://arubanetworking.hpe.com/techdocs/ArubaDocPortal/content/cons-cp-home.htm (HPE Aruba Networking documentation portal; located via an earlier search, not fetched)
- https://csrc.nist.gov/pubs/fips/203/final (NIST)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0)
