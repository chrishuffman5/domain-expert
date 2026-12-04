# F5 BIG-IP Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

BIG-IP implements TLS in TMM (its own SSL stack), so PQC support is decided by the **TMOS version**, not by an OS library. PQ key exchange is configured as a `dh-groups` entry in an LTM **cipher rule**, wrapped in a **cipher group**, attached to a Client SSL (and, from 21.1, Server SSL) profile.

## Quantum exposure inventory

| Use of public-key crypto | BIG-IP object | Quantum risk | Urgency |
|---|---|---|---|
| Client-side TLS termination on virtual servers | Client SSL profile | ECDHE key exchange: harvest-now-decrypt-later (HNDL) | **Urgent** |
| Server-side TLS re-encryption to pool members | Server SSL profile | HNDL on the backend leg | **Urgent** across untrusted networks / cloud |
| SSL Forward Proxy / SSL Orchestrator (decrypt-and-inspect) | Client + Server SSL with forging CA | Both legs HNDL; forging CA key is high value | Urgent |
| APM SSL-VPN / Zero Trust Access tunnels | Network Access, Edge Client | HNDL of tunnelled traffic | **Urgent** |
| Certificates, OCSP, mTLS (client cert auth) | `sys crypto cert/key`, `ca-file` | RSA/ECDSA forgery later | Lower; follow CA ecosystem |
| Management plane (TMUI/iControl REST, SSH) | `sys httpd`, `sys sshd` | HNDL of admin sessions and credentials | Medium |
| Device trust / HA config sync, BIG-IQ, iHealth uploads | device certificates | Forgery/HNDL of control traffic | Medium |
| Software image / iApp signatures, HSM-wrapped keys (FIPS, netHSM, cloud HSM) | platform | Long-lived signing roots | Plan; vendor-controlled |
| IPsec tunnels (`net ipsec`) | IKE | HNDL | Urgent; no PQ IKE in BIG-IP found yet |

## Vendor PQC status

| TMOS version | PQC capability | Source |
|---|---|---|
| 17.5.0 | Hybrid `X25519KYBER768` (pre-standard Kyber) in TLS 1.3, client side | F5 techdocs 17.5.1 "Integrating PQC" |
| 17.5.1 | Hybrid `X25519MLKEM768` (FIPS 203 ML-KEM) in TLS 1.3, client side; F5 says `X25519KYBER768` "will be deprecated soon" | F5 techdocs; F5 DevCentral |
| 21.0 | Same documentation as 17.5.1 for client-side PQC; no new PQC features announced | F5 techdocs 21.0.0; F5 21.1 GA blog |
| 21.1 (GA announced 2026-05-06) | New NIST hybrid groups `SecP256r1ML-KEM-768` and `SecP384r1ML-KEM-1024` for **both client- and server-side** connections and SSL Forward Proxy; Zero Trust Access TLS/SSL VPN with X25519 + ML-KEM-768 | F5 BIG-IP v21.1 GA blog |

- PQC on BIG-IP is **TLS 1.3 only** ("PQC implementation is compatible only with the TLS 1.3 protocol"). [F5 techdocs]
- **Certificates**: server authentication stays RSA/ECDSA; no ML-DSA/SLH-DSA certificate support documented. [F5 DevCentral; UNVERIFIED for 21.1]
- **FIPS**: F5 describes 21.1 groups as aligned with FIPS 203; no FIPS 140-3 validation of the ML-KEM implementation is stated. [F5 blog]
- **IPsec**: quantum-secure IPsec tunnelling for Zero Trust Access is "expected ... in the not-too-distant future". [F5 21.1 blog]
- Exact tmsh spelling of the 21.1 groups (the blog writes `SecP256r1ML-KEM-768`; other stacks use `SecP256r1MLKEM768`): [UNVERIFIED] -- list the accepted values with tab-completion in tmsh.

## Configuration

### Client side (17.5.1+)

```bash
tmsh show sys version        # must be 17.5.1 or later for ML-KEM

# Cipher rule: PQ hybrid group first, then DEFAULT groups as classical fallback
tmsh create ltm cipher rule PQC_RULE cipher DEFAULT dh-groups X25519MLKEM768:DEFAULT signature-algorithms DEFAULT
tmsh create ltm cipher group PQC_GROUP allow add { PQC_RULE }

# Client SSL profile that uses the cipher group (ciphers must be 'none' when a group is set)
tmsh create ltm profile client-ssl PQC_CSSL defaults-from clientssl cipher-group PQC_GROUP ciphers none options { dont-insert-empty-fragments }

tmsh modify ltm virtual VS_APP profiles add { PQC_CSSL { context clientside } }
```

- Make sure TLS 1.3 is enabled: remove the `no-tlsv1.3` option from the profile (the DevCentral walkthrough calls this out).
- F5's KB-recommended transition string is `X25519MLKEM768:X25519KYBER768:DEFAULT`. Drop `X25519KYBER768` once clients no longer need it; DevCentral reports Chrome 138 did not negotiate `X25519KYBER768` but did negotiate `X25519MLKEM768`.
- To force classical X25519 (e.g. a client or middlebox that breaks on large ClientHello key shares), use a cipher rule with `dh-groups X25519:DEFAULT` -- DevCentral thread "Force Client-SSL Profile to X25519".

### Server side (21.1+)

Use the same cipher-rule / cipher-group approach on a **Server SSL** profile with the 21.1 NIST groups (`SecP256r1ML-KEM-768`, `SecP384r1ML-KEM-1024`; check exact tmsh token). Before 21.1, F5 documents PQC only for the client side; the backend leg stays classical. [UNVERIFIED: exact tmsh syntax for server-ssl in 21.1]

```bash
tmsh create ltm cipher rule PQC_SRV_RULE cipher DEFAULT dh-groups <21.1-PQ-group>:DEFAULT signature-algorithms DEFAULT
tmsh create ltm cipher group PQC_SRV_GROUP allow add { PQC_SRV_RULE }
tmsh create ltm profile server-ssl PQC_SSSL defaults-from serverssl cipher-group PQC_SRV_GROUP ciphers none
tmsh modify ltm virtual VS_APP profiles add { PQC_SSSL { context serverside } }
```

### CNSA 2.0 direction

For National Security Systems, CNSA 2.0 calls for ML-KEM-1024; on BIG-IP that maps to `SecP384r1ML-KEM-1024` from 21.1. F5 publishes federal compliance guidance on DevCentral ("Meeting the Federal Quantum Challenge").

## Verification

```bash
tmsh list ltm cipher rule PQC_RULE           # dh-groups shows X25519MLKEM768
tmsh show ltm profile client-ssl PQC_CSSL    # handshake/protocol counters
tmsh show ltm virtual VS_APP

# From a client with OpenSSL 3.5+
openssl s_client -groups X25519MLKEM768 -tls1_3 -connect vip.example.com:443 </dev/null 2>/dev/null | grep -i group
#  -> "Negotiated TLS1.3 group: X25519MLKEM768"

# Packet capture on BIG-IP (ClientHello/ServerHello key_share, group 0x11EC = X25519MLKEM768)
tcpdump -ni 0.0:nnnp -s0 -w /var/tmp/pqc.pcap host <client-ip> and port 443
```

Browsers: Chrome/Edge DevTools > Security shows the key exchange as `X25519MLKEM768`.

## Interim hardening

- Upgrade to 17.5.1+ (client side) or 21.1+ (both sides); PQC support began in 17.5.0, so 17.1.x and earlier have none.
- TLS 1.3 on all client SSL profiles; AES-256-GCM preferred for long-confidentiality applications.
- Keep server-side traffic on trusted segments until 21.1, or terminate the backend leg on a PQ-capable proxy.
- Restrict management-plane exposure (self-IP port lockdown, management VLAN) since it is not PQ-protected.
- Use short certificate lifetimes with automated renewal (ACME, BIG-IQ, Key Vault/Venafi integration) to prepare for PQ signatures.

## Gaps and roadmap

- No ML-DSA certificates documented. [UNVERIFIED]
- Server-side PQC before 21.1 not documented; the 17.5.1/21.0 "Configure through Server-SSL profile" section actually shows client-ssl commands.
- IPsec PQ is roadmap only.
- Hardware SSL offload (Nitrox/FPGA) handling of ML-KEM vs software path: not stated. [UNVERIFIED]

## Sources

- https://techdocs.f5.com/en-us/bigip-17-5-1/big-ip-system-ssl-administration/integrating-pqc-on-the-client-side.html (fetched 2026-12-04)
- https://techdocs.f5.com/en-us/bigip-21-0-0/big-ip-system-ssl-administration/integrating-pqc-on-the-client-side.html (fetched 2026-12-04)
- https://www.f5.com/company/blog/f5-big-ip-v21-1-is-now-generally-available-bringing-pqc-and-ai-security-enhancements (fetched 2026-12-04)
- https://community.f5.com/t/future-proofing-your-network-enabling-quantum-ciphers-on-f5-big-ip-tmos-17-5-1/76360 (fetched 2026-12-04, vendor community article)
- https://community.f5.com/t/force-client-ssl-profile-to-x25519-instead-of-post-quantum-cryptography/77320 (located 2026-12-04 via search)
- https://community.f5.com/t/meeting-the-federal-quantum-challenge-how-f5-enables-compliance-with-new-government-mandates/76456 (located 2026-12-04 via search)
- https://cdn.f5.com/product/bugtracker/ID1517557.html (located 2026-12-04 via search) - "Hybrid X25519_Kyber768 Post Quantum Cryptography Support"
- https://www.rfc-editor.org/rfc/rfc10024 (located 2026-12-04 via search) - IETF RFC 10024
