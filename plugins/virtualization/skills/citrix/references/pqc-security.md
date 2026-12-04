# Citrix Hypervisor / XenServer / XCP-ng: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

> Research note: XenServer/XCP-ng documentation could not be fetched or searched in this pass (shared research budget exhausted). No XenServer PQC statement was located; vendor-specific claims are marked [UNVERIFIED]. Citrix desktop delivery (HDX/ICA, EDT, StoreFront) is outside this skill; for NetScaler Gateway, which documents front-end hybrid PQC, see the `netscaler` skill (networking plugin).

## Quantum exposure inventory

| Surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| XAPI management API (443): XenCenter, xe `-s`, Xen Orchestra, backup tools | TLS key exchange (dom0 TLS stack) | Harvest-now-decrypt-later (HNDL) of admin sessions and credentials | High |
| Pool member to pool master XAPI traffic | TLS; certificate verification optional in newer releases [UNVERIFIED] | HNDL | High |
| XenMotion / Storage XenMotion streams between hosts or pools | Migration transport; encryption [UNVERIFIED] | HNDL or plaintext of guest memory/disks | Urgent across untrusted links |
| Console proxy (VNC over XAPI) | TLS | HNDL of console sessions | Medium |
| dom0 SSH | OpenSSH KEX | HNDL | Medium |
| Storage traffic (NFS, iSCSI, SMB) | Usually unencrypted | Readable today | Isolate first |
| Host certificates, update/hotfix signing | RSA signatures | Forgery later | Medium |

## Vendor PQC status

- XenServer 8 / Citrix Hypervisor 8.2 / XCP-ng 8.x: no PQC feature (ML-KEM key exchange, ML-DSA certificates) or roadmap found [UNVERIFIED: absence not confirmed].
- dom0 is a CentOS-derived Linux; its OpenSSL/OpenSSH (and the TLS terminator in front of XAPI) decide PQ capability [UNVERIFIED versions]. A dom0 based on OpenSSL older than 3.5 cannot offer `X25519MLKEM768`.
- Adjacent Citrix products: NetScaler ADC 14.1 and 13.1 document front-end hybrid PQC; Citrix Virtual Apps and Desktops 2507 added quantum-ready features (secondary source); Citrix published a December 2026 blog on preparing for the shortened PQC timeline. [via `netscaler` skill research]

## Configuration

No PQC setting exists [UNVERIFIED]. Do what is available:

```bash
# dom0 library versions (read-only)
openssl version; ssh -V; rpm -q openssl stunnel 2>/dev/null
# Install a CA-signed certificate for XAPI instead of the self-signed default
xe host-server-certificate-install certificate=host.pem private-key=host.key certificate-chain=chain.pem
# Turn on pool certificate verification where supported (XenServer 8 / CH 8.2 CU1+) [UNVERIFIED command availability]
xe pool-enable-tls-verification
```

- Dedicate a migration network (set in XenCenter pool properties) and never route XenMotion across untrusted links without a VPN.
- Disable dom0 SSH when not in use, and use key-based authentication.

## Verification

```bash
# XAPI endpoint: TLS version and group (OpenSSL 3.5+ client)
openssl s_client -connect xs-host01.example.com:443 -tls1_3 -groups X25519MLKEM768:X25519:P-256 </dev/null 2>&1 \
  | grep -E 'Protocol|Negotiated TLS1.3 group|Server Temp Key'
# dom0 SSH KEX
ssh -v root@xs-host01 true 2>&1 | grep 'kex: algorithm'
```

Expect classical results today; treat the management plane as classical until a release states otherwise.

## Interim hardening

- Always isolate management, storage and migration networks (the skill's network-separation guidance doubles as quantum hardening: less traffic can be recorded).
- Carry cross-site XenMotion, pool management and backup traffic inside a PQC-capable IPsec/VPN tunnel (see the `ipsec` or `wireguard` skills).
- Enforce TLS 1.2+ for XAPI clients and enable pool TLS verification; replace self-signed certificates with short-lived internal-CA certificates.
- Encrypt guest disks inside the guest (LUKS/BitLocker AES-256) where data is long-lived, since SR storage traffic is typically plaintext.
- For Citrix desktop delivery in front of these hosts, terminate users on NetScaler Gateway with its hybrid PQC front-end (see the `netscaler` skill).

## Gaps and roadmap

- No XenServer/XCP-ng PQC roadmap located [UNVERIFIED].
- XenMotion transport encryption and dom0 TLS stack versions [UNVERIFIED].
- HDX/EDT (DTLS) PQ status belongs to the CVAD product and was not verified here [UNVERIFIED].

## Sources

- https://docs.netscaler.com/en-us/citrix-adc/current-release/ssl/hybrid-pqc.html (fetched 2026-12-04 by the `netscaler` skill; metadata only)
- https://www.citrix.com/blogs/2026-12/the-post-quantum-timeline-just-got-shorter-here-is-how-citrix-can-help-you-prepare-for-the-change (located via search 2026-12-04, not fetched)
- https://www.helpnetsecurity.com/2025/07/31/citrix-pqc-cvad-2507/ (secondary source; located via search 2026-12-04, not fetched)
- XenServer documentation (docs.xenserver.com) and XCP-ng docs: not fetched in this pass.
- https://csrc.nist.gov/pubs/fips/203/final (NIST ML-KEM; not re-fetched)
