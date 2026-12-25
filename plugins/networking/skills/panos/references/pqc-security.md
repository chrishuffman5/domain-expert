# PAN-OS Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Site-to-site IPsec (IKEv2/IKEv1) | (EC)DH key exchange, RSA/ECDSA or PSK auth | Harvest-now-decrypt-later (HNDL) on recorded tunnels | **Urgent** |
| GlobalProtect portal/gateway (TLS, IPsec) | TLS ECDHE, RSA/ECDSA server certs | HNDL on remote-access sessions | High |
| SSL Forward Proxy / Inbound Inspection | Firewall terminates both TLS legs; forward-trust CA signs leaf certs | HNDL on both legs; PQC clients (Chrome, Firefox, Go, OpenSSL 3.5) already offer X25519MLKEM768 | High |
| Management plane (web UI, XML/REST API, SSH, Panorama-firewall link) | TLS, SSH, device certificates | HNDL on admin sessions/config exports | Medium |
| Certificate authentication (IKE, GlobalProtect, User-ID, syslog TLS) | RSA/ECDSA signatures | Forgery once a CRQC exists; not retroactive | Medium (long-lived roots matter) |
| Software/content image signing | Vendor signatures | Forgery later | Vendor-owned |

Key exchange is the urgent item: anything recorded today can be decrypted later. Signatures only need to be quantum-safe before a cryptographically relevant quantum computer exists, but long-lived CAs and firmware roots must be planned early.

## Vendor PQC status (Palo Alto Networks "Quantum Security" documentation)

| Capability | PAN-OS version | Notes |
|---|---|---|
| Post-quantum pre-shared keys (PQ PPK, RFC 8784) for IKEv2 | 11.1+ | Mixes an out-of-band secret into IKEv2 key derivation; some third-party vendors accept fewer PPKs |
| IKEv2 hybrid key exchange (RFC 9370 multiple key exchanges + RFC 9242 IKE_INTERMEDIATE) | 11.2+ | Up to 7 additional key-exchange rounds in IKE and IPsec crypto profiles; ML-KEM and other KEM families |
| PQC detection and control (allow/block PQ key exchange without decrypting) | 10.2+ | Use when decryption cannot yet handle PQC client hellos |
| PQC visibility (cipher fields in logs, Threat IDs) | All non-EoL versions | |
| Cryptographic inventory and remediation (Quantum-Safe Security app in Strata Cloud Manager) | All non-EoL (10.2, 11.1, 11.2, 12.1) | Inventories classical vs PQ cipher usage |
| PQC decryption and inspection (forward proxy + inbound inspection of PQ TLS) | 12.1+ | |
| PQC Cipher Translation (PQ on one leg, classical on the other) | 12.1+ | KEM families: PQC-Standard (ML-KEM, Kyber) and PQC-Experimental (Frodo, BIKE, HQC) in the decryption profile |
| PQC crypto agility framework | 12.1+ | |
| Quantum-safe TLS on management plane (NGFW and Panorama) | 12.1+ | |
| PQC-TLSv1.3 on the Authentication Portal (SSL/TLS service profile) | 12.2+ | https://docs.paloaltonetworks.com/ngfw/new-features/by-version/panos/12-2 |
| Quantum Key Distribution (ETSI GS QKD 014) between NGFWs | 12.1+ | |
| ML-DSA / SLH-DSA certificates for IKE or GlobalProtect auth | Not documented | No vendor statement found as of 2026-12-04 |
| FIPS 140-3 validation of the ML-KEM implementation | Not documented | [UNVERIFIED] check the CMVP listing for your PAN-OS module |

Drift note: older internal notes claimed 11.2 supported "PQC-only IKEv2" with ML-DSA/SLH-DSA authentication and that 12.1 PQC inspection requires PA-5500 hardware. Neither appears in the vendor's support matrix. Re-check 2026-12-05: the matrix lists PA-400/1400/3400/5400, other Gen5 and VM-Series as "Quantum-Ready" and PA-5500 as "Quantum-Optimized" (higher PQC performance), so PA-5500 is not a stated requirement; PQC-only IKEv2 and ML-DSA remain undocumented.

## Configuration

### IKEv2 hybrid key exchange (11.2+, RFC 9370/9242)

1. **IKE Gateway** (Network > Network Profiles > IKE Gateways):
   - General > Version: **IKEv2 only mode**. In "IKEv2 preferred" mode the gateway can fall back to IKEv1 and PQ features are unavailable.
   - Enable **IKEv2 Fragmentation**: ML-KEM public keys/ciphertexts (800 to 1,568 bytes) push IKE messages past typical MTUs.
   - Advanced Options > PQ KEM > **Enable Post-Quantum Key Exchange** (disabled by default).
   - Optional: **Block IKEv2 if vulnerable cipher is used** to refuse new peerings that do not complete a PQ KEM (existing tunnels continue).
   - Dynamic-peer gateways sharing one local IP must share the same IKE Crypto profile, NAT-T, fragmentation and PQ KEM settings.
2. **IKE Crypto profile** (Network > Network Profiles > IKE Crypto):
   - DH Group 20 or higher, AES-256-GCM, shorter key lifetime; set IKEv2 Authentication Multiple > 0 to force periodic re-authentication.
   - Advanced Options > **Post-Quantum IKEv2 Additional Key Exchange** rounds 1 to 7. At least one PQC KEM is required; leave unused rounds as None. List order is preference order. Vendor recommends NIST security level 3 or higher (ML-KEM-768/ML-KEM-1024).
3. **IPsec Crypto profile** (Network > Network Profiles > IPSec Crypto):
   - DH Group 20+, AES-256-GCM, SHA-384+, shorter lifetime.
   - Advanced Options > **Post-Quantum IPSec Additional Key Exchange** rounds: one KEM per round; every round must match the peer or rekey fails.
4. Commit and hand the exact gateway + both profiles to the peer administrator.

### PQ PPK (11.1+, RFC 8784)

Configure under the IKE Gateway (IKEv2 only) per "Configure Post-Quantum IKEv2 VPNs with RFC 8784 PPKs". PPKs must be high-entropy and distributed out of band; both peers must hold the same PPK ID and value. Use PPK where the peer cannot do RFC 9370 (older ASA, strongSwan without ML-KEM) or as defense in depth.

### TLS decryption and cipher translation (12.1+)

- Decryption profile: enable the PQC KEM families you will accept on each leg; Cipher Translation lets the firewall speak ML-KEM hybrid to clients/servers that support it and classical to legacy endpoints.
- Pre-12.1: PQ hybrid client hellos cannot be decrypted. Use PQC detection and control (10.2+) to block the PQ key-share so clients fall back to classical groups, or add no-decrypt rules. Never silently weaken the client side without recording it as an accepted risk.

## Verification

- `show vpn ike-sa gateway <name>` and `show vpn ipsec-sa tunnel <name>` -- confirm SA is up after commit. [UNVERIFIED] whether the output lists additional key-exchange rounds; check the System log (IKE subtype) for PQ KEM negotiation messages.
- Monitor > Logs > System (filter `subtype eq ike`) for negotiation failures after enabling rounds; mismatched rounds surface as rekey failures.
- Decryption logs (12.1+) and Traffic logs include TLS key-exchange/cipher fields used by PQC visibility; filter for ML-KEM groups to confirm hybrid sessions.
- From a client: `openssl s_client -connect <gp-portal>:443 -groups X25519MLKEM768` (OpenSSL 3.5+) shows `Negotiated TLS1.3 group: X25519MLKEM768` only where the management/portal TLS stack supports it.

## Interim hardening (pre-11.2 or non-PQ peers)

- Move every site-to-site peer to IKEv2-only; IKEv1 has no PQ path.
- Add RFC 8784 PPKs (11.1+) to the tunnels that carry long-lived sensitive data.
- AES-256-GCM, SHA-384, DH group 20/21, PFS on every IPsec crypto profile; shorten IKE/IPsec lifetimes.
- TLS 1.3 only on GlobalProtect and management profiles where clients allow; restrict management to a dedicated network.
- Run the Quantum-Safe Security inventory to find classical-only tunnels and TLS flows.

## Gaps and roadmap

- No vendor documentation for ML-DSA/SLH-DSA certificate authentication in IKE or GlobalProtect as of 2026-12-04.
- GlobalProtect client/gateway hybrid TLS status is not documented separately from management-plane TLS. [UNVERIFIED]
- ML-KEM for IKEv2 is still an IETF draft (draft-ietf-ipsecme-ikev2-mlkem-09, transform IDs 35/36/37); third-party interop depends on peers using the same IDs.

## Sources

- https://docs.paloaltonetworks.com/network-security/quantum-security/administration/quantum-security-concepts/support-for-quantum-features (fetched 2026-12-05)
- https://docs.paloaltonetworks.com/content/techdocs/en_US/network-security/quantum-security/administration/configure-quantum-resistant-ikev2-vpns/configure-post-quantum-ikev2-vpns-with-rfc-9242-and-rfc-9370-hybrid-keys.html (fetched 2026-12-04)
- https://docs.paloaltonetworks.com/content/techdocs/en_US/network-security/quantum-security/administration/configure-quantum-resistant-ikev2-vpns/configure-post-quantum-ikev2-vpns.html (RFC 8784 PPK; title seen 2026-12-04)
- https://docs.paloaltonetworks.com/content/techdocs/en_US/whats-new/may-2024/post-quantum-hybrid-key-exchange-vpn.html (title seen 2026-12-04)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem (fetched 2026-12-04)
- https://www.rfc-editor.org/rfc/rfc9370 , https://www.rfc-editor.org/rfc/rfc9242 , https://www.rfc-editor.org/rfc/rfc8784 (IETF standards)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203)
