# Cisco NX-OS Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-search and web-fetch budgets ran out during this pass. The only Cisco source fetched for NX-OS was the Quantum-Safe Communications Roadmap PDF. No NX-OS release notes or configuration guide mentioning PQC were fetched. Re-verification 2026-12-05: the Nexus 9000 10.6(x) SSH configuration chapter was fetched (no PQ KEX listed).

## Quantum exposure inventory

| NX-OS function | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| SSH (CLI, SCP/SFTP image and config transfer, NETCONF over SSH) | ECDH/DH key exchange; RSA/ECDSA host keys | Key exchange is harvest-now-decrypt-later (HNDL) | **Urgent** |
| NX-API (HTTPS), gRPC/gNMI telemetry, Nexus Dashboard and ACI/NDFC controller links | TLS key exchange; X.509 certificates | Key exchange HNDL; certs forgeable later | **Urgent** for key exchange |
| MACsec on fabric/DCI links (MKA) | Data plane AES-GCM is symmetric; static CAK keychain is symmetric | Grover only for static CAK | Low/medium |
| VXLAN EVPN, BGP, OSPF, IS-IS, vPC peer-keepalive | No encryption; auth is symmetric (MD5/HMAC-SHA keychains) | Not exposed to Shor; plaintext is plaintext | Encrypt DCI with MACsec or IPsec |
| CloudSec (VXLAN multi-site encryption) | Symmetric data plane; keys from configured PSKs | Grover only if PSK is high-entropy [UNVERIFIED key derivation detail] | Low/medium |
| Image signing, Secure Boot, Trust Anchor module, SUDI | Vendor RSA/ECDSA signatures | Forgery later; hardware-bound | Vendor-owned |

## Vendor PQC status (as of 2026-12-04)

| Capability | Status | Source |
|---|---|---|
| NX-OS SSH PQC | Roadmap "By 2026 Dec" | Cisco Quantum-Safe Communications Roadmap (updated 2026-11-04) |
| NX-OS MACsec PQC | Roadmap "By 2026 Dec" | Same roadmap |
| Nexus Dashboard SSH PQC | Roadmap "By 2026 Dec" | Same roadmap |
| Quantum-safe "Core" DC platform | N9300 Fixed Switch (P200 based) | Same roadmap |
| NX-API HTTPS / gNMI TLS hybrid ML-KEM | Not listed for NX-OS in the roadmap | [UNVERIFIED] |
| SSH PQ KEX | Added in 10.7(1)F; none in 10.6(x), whose `ssh kexalgos` list is curve25519, DH group14/16 and ECDH P-256/P-521 only | NX-OS 10.7(1)F release notes; 10.6(x) Security Configuration Guide, SSH chapter |
| IKEv2/IPsec ML-KEM on Nexus | Not listed; use a router or firewall for PQ IPsec | [UNVERIFIED] |
| PQC Secure Boot / PQ image signing | Not stated for NX-OS | [UNVERIFIED] |

The roadmap does not say what "PQC for MACsec" means mechanically. MACsec encryption is already symmetric; the likely scope is PQ protection of key distribution (EAP-TLS-derived CAKs or externally supplied keys) [UNVERIFIED].

## Configuration

- Check what the SSH server offers before and after each upgrade (see Verification). When the release that implements the roadmap ships, do not pin a classical-only KEX list; if NX-OS lets you restrict algorithms, keep the PQ hybrid first and a classical fallback after it. NX-OS restricts KEX with `ssh kexalgos` (10.4(2)F+); no PQ keyword exists in 10.6(x), and PQ KEX arrives in 10.7(1)F.
- Reach NX-OS management through a PQ-capable jump host (OpenSSH 10.0 defaults to `mlkem768x25519-sha256`) in the management VRF, so only the last local hop is classical.
- NX-API and gNMI clients (Ansible, collectors, Nexus Dashboard) should run OpenSSL 3.5+ or Go 1.24+ so they negotiate hybrid as soon as the switch offers it.
- MACsec on DCI and leaf-spine links: 256-bit cipher (`GCM-AES-XPN-256`) and a high-entropy static CAK keychain with scheduled rotation. A static CAK involves no public-key exchange to harvest.
- PQ IPsec between sites belongs on a PQ-capable router or firewall (IOS XE 26.1+ `pqc mlkem768`, PAN-OS, FortiOS); see the `ipsec` skill.

## Verification

```
show ssh server                 ! SSH server state and keys
show ssh key
show macsec mka session details
show macsec secy statistics
```

From a management client:

```
ssh -vv admin@<switch> 2>&1 | grep 'kex: algorithm'
nmap -p22 --script ssh2-enum-algos <switch>
openssl s_client -connect <switch>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
```

Run the `openssl` check (OpenSSL 3.5+ client) against the NX-API port and the gRPC port as well. A classical result (`X25519`) is expected until NX-OS ships TLS PQC.

## Interim hardening

- SSHv2 only, strongest classical KEX, AES-256 ciphers, ECDSA P-384 or RSA 3072+ host keys; disable Telnet and HTTP.
- `nxapi https` only, TLS 1.2+ (1.3 where offered), management VRF only, source-restricted.
- Encrypt every DCI path (MACsec or PQ-capable IPsec on an edge router).
- Inventory platforms by Trust Anchor generation and the roadmap's "Core" list (N9300 P200) for hardware refresh planning.
- AES-256 for SNMPv3 privacy; HMAC-SHA-256 keychains for routing protocols where supported.

## Gaps and roadmap

- SSH PQ and hybrid key exchange ships in 10.7(1)F (https://www.cisco.com/c/en/us/td/docs/dcn/nx-os/nexus9000/107x/release-notes/cisco-n9000-series-nxos-release-notes-1071F.html); algorithm names and syntax were not read, so take them from the 10.7 Security Configuration Guide. MACsec PQC is a roadmap item "by 2026 Dec" not confirmed in the 10.7(1)F notes. [UNVERIFIED]
- No NX-OS statement on TLS (NX-API, gNMI) PQC or PQ image signing. [UNVERIFIED]

## Sources

- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (fetched 2026-12-04; last updated 2026-11-04)
- https://blogs.cisco.com/developer/post-quantum-key-exchange-on-cisco-routers-ipsec-series-part-9 (fetched 2026-12-04 by the `ipsec` skill pass; IOS XE IKEv2 reference point)
- https://www.cisco.com/c/en/us/td/docs/dcn/nx-os/nexus9000/106x/configuration/security/cisco-nexus-9000-series-nx-os-security-configuration-guide-release-106x/m-configuring-ssh-and-telnet.html (fetched 2026-12-05)
- https://csrc.nist.gov/pubs/fips/203/final (NIST)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0)
