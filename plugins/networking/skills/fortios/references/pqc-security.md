# FortiOS Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| IPsec site-to-site, ADVPN, dial-up (IKEv1/IKEv2) | (EC)DH key exchange; PSK or RSA/ECDSA certificate auth | Harvest-now-decrypt-later (HNDL) | **Urgent** |
| Agentless VPN (formerly SSL VPN web mode) and SSL VPN tunnel mode | TLS ECDHE, server certificate | HNDL | High |
| SSL/SSH deep inspection (flow and proxy mode) | FortiGate terminates both TLS legs; inspection CA re-signs leaf certs | HNDL on both legs; browsers already send X25519MLKEM768 key shares | High |
| ZTNA access proxy | TLS, client certificates from EMS | HNDL, forgery later | High |
| HTTPS/SSH administration, FortiManager/FortiAnalyzer (FGFM, OFTP), Security Fabric | TLS, SSH, device certificates | HNDL on admin and log channels | Medium |
| Certificate authentication (IKE, ZTNA, Fabric) and firmware signing | RSA/ECDSA signatures | Forgery once a CRQC exists | Medium (long-lived roots) |

## Vendor PQC status

| Capability | FortiOS version | Notes |
|---|---|---|
| IKEv2 additional key exchanges `addke1`..`addke7` (RFC 9370) with ML-KEM-512/768/1024 | 7.6.1+ | IKEv2 only; also Kyber, FrodoKEM, BIKE, HQC values (non-standard) |
| Post-quantum preshared key (RFC 8784) `ppk` disable/allow/require | Present in the phase1-interface schema | [UNVERIFIED] first FortiOS release; confirm on your build with `set ppk ?` |
| QKD key retrieval (ETSI GS QKD 014 API) `qkd` disable/allow/require | 7.4+ (vendor press: QKD since 7.4) | Hybrid QKD + PQC key establishment documented in 7.6.6 admin guide |
| Hybrid PQC TLS 1.3 in SSL deep inspection, flow mode (X25519MLKEM768 and other ML-KEM groups) | 7.6.5 | Needs the updated IPS engine |
| PQC for agentless VPN | 7.6.5 | Admin-guide topic "Post-Quantum Cryptography for Agentless VPN" |
| Quantum-resistant TLS on HTTPS management | 7.6.5 [UNVERIFIED] | Carried over from this skill's 7.6 notes; no vendor page fetched |
| ML-DSA / SLH-DSA certificate authentication for IKEv2 (RFC 7427 digital signature auth, RFC 8420 `identity` hash) | 8.0.0 | ML-DSA-65 and SLH-DSA-SHA2-128f examples |
| FIPS 140-3 validation of ML-KEM | Not documented | [UNVERIFIED] |

Drift note: earlier notes said "PQC features require 7.6.5 specifically". IPsec ML-KEM (`addke*`) is documented from 7.6.1; 7.6.5 adds the TLS-side features (flow-mode deep inspection, agentless VPN).

## Configuration

### IPsec hybrid ML-KEM (7.6.1+)

`addke*` options only appear after `ike-version 2` is set (otherwise: `command parse error before 'addke1'`).

```
config vpn ipsec phase1-interface
    edit "to-dc1"
        set ike-version 2
        set proposal aes256gcm-prfsha384
        set dhgrp 20 21
        set addke1 ml-kem-768        # list values with: set addke1 ?
        set addke2 ml-kem-1024       # optional further rounds (up to addke7)
    next
end
```

- Value spelling follows the CLI/Ansible schema (`ml-kem-512`, `ml-kem-768`, `ml-kem-1024`; numeric IDs 35/36/37 also accepted). Always confirm with `set addke1 ?` on your build.
- Each `addkeN` round must match the peer in order; the classical `dhgrp` stays in place so the result is hybrid.
- Prefer ML-KEM over `kyber*`, `frodo-*`, `bike-*`, `hqc*`: those are pre-standard or experimental and will not interoperate with third-party RFC 9370 peers using ML-KEM IDs.
- ML-KEM messages are large; keep IKE fragmentation enabled (`set fragmentation enable`, default on) and watch for MTU drops.

### Post-quantum preshared key (RFC 8784)

```
config vpn ipsec phase1-interface
    edit "to-dc1"
        set ike-version 2
        set ppk require              # or allow during migration
        set ppk-identity "dc1-ppk-01"
        set ppk-secret 0x<64+ hex chars of high-entropy key>
    next
end
```

Use PPK with third-party peers that lack RFC 9370 (for example older Cisco ASA 9.18+), or as defence in depth alongside `addke*`.

### PQ signature authentication (8.0+)

```
config vpn ipsec phase1-interface
    edit "to-dc1"
        set ike-version 2
        set authmethod signature
        set digital-signature-auth enable
        set signature-hash-alg identity
        set certificate "<ML-DSA-65 local cert>"
        set peer "<user peer referencing ML-DSA CA>"
    next
end
```

### SSL deep inspection (7.6.5+, flow mode)

Upgrade the IPS engine with the firmware; hybrid ML-KEM key shares from clients are then handled instead of breaking connections. Before 7.6.5 the old IPS engine could not complete hybrid PQC handshakes (clients failed to reach PQC servers).

## Verification

- `diagnose vpn ike gateway list name <tunnel>` -- shows the established SA; 8.0 output includes a `PQC-KEM (IKE): yes/no` field.
- `diagnose debug application ike -1` + `diagnose debug enable` -- watch the IKE_INTERMEDIATE exchange and, on 8.0, `signature verification succeeded using ML-DSA-65`.
- `diagnose ips ssl status` -- under "TLS 1.3 (EC)DHE Named Groups" shows counters for `x25519mlkem768`, `secp256r1mlkem768`, `secp384r1mlkem1024`, `mlkem512/768/1024`.
- From a client: `openssl s_client -connect <fortigate>:443 -groups X25519MLKEM768` (OpenSSL 3.5+) to test agentless VPN / admin GUI key exchange.

## Interim hardening (pre-7.6.1 or non-PQ peers)

- Move all tunnels to IKEv2; IKEv1 has no PQ path.
- AES-256-GCM with PRF-SHA384, DH group 20/21, PFS on phase 2, shorter keylife.
- Add RFC 8784 PPK where the peer supports it.
- Restrict HTTPS/SSH admin to trusted hosts and a management VDOM/interface; TLS 1.3 only (`set admin-https-ssl-versions tlsv1-3`).
- Prefer IPsec or ZTNA over SSL VPN tunnel mode for long-lived sensitive traffic.

## Gaps and roadmap

- ML-KEM for IKEv2 is still an IETF draft (draft-ietf-ipsecme-ikev2-mlkem-09); IDs 35/36/37 match the draft.
- FortiClient-side PQC for IPsec/SSL VPN is not covered by FortiOS docs. [UNVERIFIED]
- Proxy-mode deep inspection PQC status is not stated separately from flow mode. [UNVERIFIED]

## Sources

- https://community.fortinet.com/t5/FortiGate/Technical-Tip-Unable-to-configure-enhancing-security-with-Post/ta-p/379968 (fetched 2026-12-04; 7.6.1 addke values, IKEv2 requirement)
- https://docs.fortinet.com/document/fortigate/7.6.5/administration-guide/229631 ("Post-Quantum Cryptography for IPsec key exchange", title fetched 2026-12-04)
- https://docs.fortinet.com/document/fortigate/7.6.0/new-features/90507 (hybrid PQC in SSL deep inspection, flow mode, 7.6.5; fetched 2026-12-04)
- https://docs.fortinet.com/document/fortigate/7.6.5/administration-guide/43632 ("Post-Quantum Cryptography for Agentless VPN", title fetched 2026-12-04)
- https://docs.fortinet.com/document/fortigate/7.6.6/administration-guide/249519 ("Applying hybrid QKD and PQC in IPsec key establishment", title fetched 2026-12-04)
- https://docs.fortinet.com/document/fortigate/8.0.0/new-features/316673 (IKEv2 ML-DSA/SLH-DSA signature auth; fetched 2026-12-04)
- https://docs.ansible.com/projects/ansible/latest/collections/fortinet/fortios/fortios_vpn_ipsec_phase1_interface_module.html (addke/ppk/qkd schema; fetched 2026-12-04)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem (fetched 2026-12-04)
- https://www.rfc-editor.org/rfc/rfc9370 , https://www.rfc-editor.org/rfc/rfc8784 (IETF)
- https://itwire.com/guest-articles/company-news/fortinet-advances-quantum-safe-security-to-guard-against-emerging-quantum-threats.html (secondary: Fortinet press release, July 2025)
