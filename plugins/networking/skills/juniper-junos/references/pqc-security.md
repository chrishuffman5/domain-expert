# Juniper Junos Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: 2026-12-05 re-check fetched Juniper's "Get Started with PQC" page (PKI guide). It names a hybrid sntrup761+X25519 SSH key exchange, PQC-signed Junos OS/Evolved images (CNSA 2.0), and OpenSSL 3.5 plus Leancrypto as the crypto libraries, and defers release/platform support to Feature Explorer. It does not map ML-KEM to IKEv2 or TLS.

## Quantum exposure inventory

| Junos function | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| SSH (CLI, NETCONF over SSH on 830, PyEZ, SCP/SFTP) | ECDH/DH key exchange; RSA/ECDSA/Ed25519 host keys | Key exchange is harvest-now-decrypt-later (HNDL) | **Urgent** |
| gNMI/gRPC telemetry, J-Web HTTPS, Apstra and Mist controller connections | TLS key exchange; certificates | Key exchange HNDL | **Urgent** |
| SRX IKEv2 IPsec, MX/EX IPsec (`ike`/`ipsec`) | DH/ECDH; RSA/ECDSA certs or PSK | HNDL on tunnel traffic | **Urgent** |
| MACsec (MKA, static CAK or dynamic via 802.1X) | Symmetric data plane; static CAK symmetric; dynamic CAK depends on EAP-TLS | Static CAK: Grover only; EAP-TLS: HNDL | Medium |
| Routing protocol auth (IS-IS, OSPF, BGP MD5/TCP-AO, keychains), NTP keys | Symmetric | Not exposed to Shor | Low |
| RPKI validation (`routing-options validation`) | RSA signatures on ROAs | Forgery later; ecosystem-wide | Track RPKI standards |
| Image signing, Secure Boot, TPM-backed boot on newer platforms | Vendor signatures | Forgery later; hardware-bound | Vendor-owned |

## Vendor PQC status (as of 2026-12-04)

| Capability | Status | Source |
|---|---|---|
| Quantum-safe IPsec VPN with RFC 8784 PPK | Junos OS 22.4R1+, SRX1500 and higher, vSRX3.0; needs the JUNOS ike and JUNOS Key Manager packages | Juniper Quantum-Safe IPsec VPN page |
| PPK sources | Static key profile, or a quantum key manager profile following ETSI GS QKD 014 (KME over HTTPS with mutual TLS) | Same page |
| ML-KEM / RFC 9370 additional key exchange in IKEv2 | Not mentioned on the page | [UNVERIFIED] |
| SSH PQ KEX in `system services ssh key-exchange` | Hybrid Streamlined NTRU Prime 761 + X25519 documented; keyword `sntrup761x25519-sha512`, in the 25.4R1 and 26.2R1 configuration models (platforms: see Feature Explorer); no ML-KEM SSH KEX in those models | Juniper Get Started with PQC page; github.com/Juniper/yang |
| TLS hybrid ML-KEM for gNMI/J-Web | Not stated; the PQC page lists OpenSSL 3.5 as a library but gives no TLS group config | [UNVERIFIED] |
| PQC image signing | PQC-signed Junos OS and Junos OS Evolved images, stated to comply with CNSA 2.0; signature algorithm and releases not named | Juniper Get Started with PQC page |
| Junos EVO (Linux-based) PQC | Not confirmed; EVO's OpenSSH/OpenSSL versions decide SSH/TLS | [UNVERIFIED] |

## Configuration

### Quantum-safe IPsec with PPK (SRX, 22.4R1+)

Static PPK profile or QKD key manager (ETSI GS QKD 014):

```
set security key-manager profiles QKD-KM quantum-key-manager url https://<kme-address>
set security key-manager profiles QKD-KM quantum-key-manager local-sae-id <sae-id>
set security key-manager profiles QKD-KM quantum-key-manager local-certificate-id <local-cert>
set security key-manager profiles QKD-KM quantum-key-manager trusted-cas <ca-profile>

set security ike gateway GW-REMOTE version v2-only
set security ike gateway GW-REMOTE ppk-profile QKD-KM
```

- Always use `version v2-only`; PPK is an IKEv2 mechanism (RFC 8784).
- The PPK protects the Child SAs and later rekeys even if the classical DH exchange is broken. Peers must share the same PPK source (same static key or the same QKD network).
- The KME link is HTTPS with mutual TLS; that link's own key exchange is classical unless the KME and Junos TLS stack support hybrid [UNVERIFIED], so keep it on a trusted local segment.
- With a static profile, generate a high-entropy key (>= 256 bits), unique per peer pair, and rotate it.

### SSH

- Inspect the server offer first (see Verification). If your release lists `sntrup761x25519-sha512` in `set system services ssh key-exchange ?`, put it first and keep a classical fallback; never pin a classical-only `key-exchange` list taken from old hardening guides.
- On releases without a PQ KEX, manage through a PQ-capable jump host (OpenSSH 10.0 defaults to `mlkem768x25519-sha256`) on the out-of-band network.

### MACsec

- Use `cipher-suite gcm-aes-xpn-256` with a 256-bit static CAK (`connectivity-association ... pre-shared-key`) on DCI and core links; rotate keys with multiple CKNs. A static CAK has no public-key exchange to harvest.

## Verification

```
show security ike security-associations detail       # PPK profile and IKE SA state
show security ipsec security-associations detail     # "Quantum Secured: Yes" per SA
show security key-manager profiles detail            # key requests Received / Success / Failed
show security macsec connections
```

From a management client:

```
ssh -vv admin@<device> 2>&1 | grep 'kex: algorithm'
nmap -p22 --script ssh2-enum-algos <device>
openssl s_client -connect <device>:<gnmi-port> -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
```

## Interim hardening

- IKEv2 only, AES-256-GCM, group 20/21, PFS on every IPsec SA; add a PPK where the peer supports RFC 8784.
- SSHv2 only (`protocol-version v2`), root login denied, strongest classical KEX and AES-256 ciphers, ECDSA P-384/Ed25519 or RSA 3072+ host keys.
- Restrict NETCONF/gNMI to the management instance and source prefixes (the existing PROTECT-RE filter).
- SNMPv3 with `privacy-aes128` is the common minimum; prefer AES-256 where the platform offers it [UNVERIFIED per platform].
- Inventory IPsec peers, management protocols and Junos/EVO versions to target upgrades when PQ SSH/TLS ships.

## Gaps and roadmap

- No Juniper source located for ML-KEM in IKEv2 or PQ TLS groups; SSH hybrid KEX and PQC-signed images are documented but without release/platform detail. [UNVERIFIED]
- PPK/QKD support is SRX-focused (SRX1500+, vSRX3.0); MX/EX/QFX IPsec PPK not confirmed. [UNVERIFIED]

## Sources

- https://www.juniper.net/documentation/us/en/software/junos/vpn-ipsec/topics/topic-map/quantum-safe-ipsec-vpn.html (fetched 2026-12-04)
- https://www.juniper.net/documentation/us/en/software/junos/pki/topics/concept/get-started-with-pqc.html (fetched 2026-12-05)
- https://www.rfc-editor.org/rfc/rfc8784 (IETF, PPK)
- https://www.rfc-editor.org/rfc/rfc9370 (IETF, multiple key exchanges)
- https://csrc.nist.gov/pubs/fips/203/final (NIST)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0)
