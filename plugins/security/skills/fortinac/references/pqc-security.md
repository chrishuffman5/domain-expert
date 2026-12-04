# FortiNAC and Post-Quantum Cryptography

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-fetch budget was exhausted during this pass. Fortinet sources were located through search but not fetched: FortiNAC-F 7.6.6 release notes, a Fortinet Community tech tip titled "TLSv1.2 disabled as of agent vF 7.6.0", FortiOS 7.6 new-features pages, and press coverage of quantum-safe encryption in FortiOS 7.6. None of the sources located covers PQC in FortiNAC.

## 1. Quantum exposure inventory

| FortiNAC surface | Public-key crypto | Risk type | Urgency |
|---|---|---|---|
| 802.1X EAP (FortiNAC RADIUS server or proxy ↔ supplicant) | TLS key exchange + EAP server certificate | Harvest-now-decrypt-later (HNDL). Recorded PEAP tunnels expose credential hashes | **High** for PEAP, medium for EAP-TLS |
| RADIUS/UDP (switch/AP ↔ FortiNAC) | MD5 shared secret | Not quantum-specific. Classically weak (Blast-RADIUS) | High. Fix classically |
| Switch/AP control via SSH (VLAN changes) and SNMPv3 | SSH key exchange + host keys | HNDL on switch credentials and config | Medium/high |
| Admin UI / REST API (HTTPS) | TLS + admin certificate | HNDL on admin sessions and API tokens | Medium |
| Persistent/dissolvable agent ↔ FortiNAC | TLS (TLS 1.2 disabled from agent F 7.6.0 per the community tech tip title) | HNDL on posture and identity data | Medium |
| Security Fabric (FortiGate, FortiAnalyzer, FortiManager connectors) | TLS + Fabric certificates | HNDL on tags, logs, policy | Medium |
| HA pair synchronization | TLS/SSH [UNVERIFIED] | HNDL on the full database | Medium |
| Captive portal | TLS + portal certificate | HNDL on guest credentials | Medium |

## 2. Vendor PQC status (as found 2026-12-04)

- **FortiNAC hybrid ML-KEM / ML-DSA:** no FortiNAC documentation found. [UNVERIFIED]
- **Fortinet platform context:** FortiOS 7.6 added quantum-safe options (press coverage of ML-KEM for IPsec; located via search, not fetched). That applies to FortiGate, not to the FortiNAC appliance. [UNVERIFIED] for any FortiNAC inheritance.
- **Agent TLS:** the community tech tip title says TLS 1.2 is disabled as of agent version F 7.6.0, which implies TLS 1.3 between agent and server. Hybrid groups on that channel: [UNVERIFIED].

## 3. Configuration and where PQC is decided

- **EAP tunnels:** decided by FortiNAC's RADIUS TLS stack plus the supplicant's stack. Windows SChannel hybrid groups (`X25519_MLKEM768`) exist from 2026 updates but are **off by default**. Classical ECDHE is the realistic outcome today.
- **SSH to switches:** the KEX is negotiated between FortiNAC's SSH client and each switch OS. Most switch OSes do not offer `mlkem768x25519-sha256` yet. Check each vendor's switch skill or datasheet. [UNVERIFIED]
- **Fabric/WAN links:** where FortiNAC talks to remote switches, FortiGates, or RADIUS clients across untrusted networks, carry the traffic in a FortiGate IPsec tunnel with ML-KEM enabled (FortiOS 7.6+; see the FortiGate skill or Fortinet docs for exact syntax).
- **Admin UI/API:** restrict to a management network, or front with a PQ-capable proxy/ZTNA access proxy.

## 4. Verification

```bash
# Admin UI / API (OpenSSL 3.5+)
openssl s_client -connect fortinac.corp.local:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -Ei 'Negotiated|group|Protocol'
# Switch SSH KEX that FortiNAC will see (from an OpenSSH 10 client on the same segment)
ssh -vv -o KexAlgorithms=mlkem768x25519-sha256 admin@switch01 2>&1 | grep -i 'kex: algorithm'
```

- EAP: capture RADIUS/EAP on the FortiNAC server (`tcpdump -i eth0 port 1812 -w eap.pcap`) and inspect the ServerHello `key_share` group (0x11EC = X25519MLKEM768) in Wireshark.

## 5. Interim hardening

- Move PEAP users to EAP-TLS. Enforce Message-Authenticator on RADIUS clients.
- Use SSHv2 with modern KEX and SNMPv3 authPriv with AES. Retire SNMPv1/v2c write communities, which are a classical risk in their own right.
- Keep agents on F 7.6.0+ (TLS 1.3 only per the tech tip title). Disable TLS 1.0/1.1 and non-AEAD ciphers on admin and portal HTTPS.
- Shorten portal, admin and RADIUS certificate lifetimes and automate renewal from the enterprise PKI (see the `pki` skill).
- Protect Fabric and WAN management links with PQ-capable IPsec on FortiGate.

## 6. Gaps and roadmap

- No FortiNAC hybrid KEX, ML-DSA, or PQC roadmap found. [UNVERIFIED]
- HA sync and Fabric connector crypto details were not reached. [UNVERIFIED]

## Sources

- https://fortinetweb.s3.amazonaws.com/docs.fortinet.com/v2/attachments/b56c3d50-1f21-11f1-b31d-02356ffb40d9/FortiNAC-F_7.6.6-Release_Notes.pdf (located via search 2026-12-04, not fetched)
- https://community.fortinet.com/fortinac-f-57/technical-tip-tlsv1-2-disabled-as-of-agent-vf-7-6-0-199830 (located via search 2026-12-04, not fetched)
- https://docs.fortinet.com/document/fortigate/7.6.0/new-features/90507 (located via search 2026-12-04, not fetched)
- https://securitybrief.co.uk/story/fortinet-adds-quantum-safe-encryption-to-fortios-7-6-update (secondary, located via search 2026-12-04, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups — SChannel hybrid groups, off by default (fetched 2026-12-04 by a sibling agent)
- Standards primer: see the `pki` and `overview` skills.
