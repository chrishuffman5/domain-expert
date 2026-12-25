# Cisco ACI Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running APIC and switch releases.

## Storage encryption

- The APIC cluster stores the whole fabric policy (tenants, contracts, L3Outs), local user credentials, AAA/RADIUS/TACACS secrets, SNMP communities, certificates and key rings (APIC HTTPS certificate, X.509 user certificates for API signature auth).
- **Configuration exports**: secure properties (passwords, keys) in exported configuration backups are protected by the APIC global AES encryption passphrase; without it they are omitted from the export [UNVERIFIED: APIC configuration guide not fetched this pass].
- Local password hashing algorithm on APIC and switches: not stated in the pages read [UNVERIFIED].
- Disk encryption of APIC appliances (UCS C225 for 6.1) and switch storage: not stated in the pages read.
- **FIPS**: APIC-ACI 6.1 uses the Cisco FIPS Object Module 7.3a (FIPS 140-3 certificate #4747) per Cisco's compliance letter.

## Transport encryption

- **APIC GUI / REST API**: HTTPS; TLS 1.2 and TLS 1.3 run on the FIPS module (6.1 letter). Protocols and ciphers are set in the Fabric > Fabric Policies > Pod > Management Access policy (`commHttps`); disable HTTP.
- **SSH** to APIC and switches (including `rescue-user`): SSHv2 on the FIPS module; settings in the same Management Access policy (`commSsh`).
- **SNMP**: SNMPv3 on the FIPS module; never use v1/v2c communities on untrusted networks.
- **Fabric infra** (APIC to leaf/spine, OpFlex to hypervisors): runs over the internal infra VLAN with device certificates; encryption details were not fetched this pass.
- **Inter-site / ISN**: not encrypted by default; use MACsec or an encrypted underlay. CloudSec is deprecated from 6.0(6).
- **Automation clients** (Cobra, Ansible `cisco.aci`, Terraform `aci`, NDO): negotiate with the APIC HTTPS endpoint using their own TLS stack.

## Post-quantum status

- Cisco's Quantum-Safe Communications Roadmap (updated 2026-11-04) lists ACI SSH (rescue user access) and TLS for HTTPS/API as roadmap items; no APIC release, TLS group names or SSH KEX names are given, and the row is not marked delivered.
- No ML-DSA certificate support and no PQ statement for fabric infra channels.
- Details and verification commands: `pqc-security.md`.

## Actions

1. Set the Management Access policy to TLS 1.2 minimum with TLS 1.3 enabled and AEAD ciphers, disable HTTP, and keep SSH and SNMPv3 only.
2. Replace the default self-signed APIC certificate with an enterprise-CA certificate (RSA 3072+ or ECDSA P-384) and a short lifetime.
3. Set the global AES encryption passphrase before taking configuration exports, and store exports on encrypted, access-controlled targets.
4. Restrict OOB management and `rescue-user` SSH to a management network or PQ-capable jump host until APIC ships PQ key exchange.
5. Encrypt inter-site links (MACsec or IPsec) and test APIC handshakes after each upgrade (`openssl s_client -groups X25519MLKEM768`, `ssh -vv`).

## Verification gaps

- Roadmap target column for the ACI row (Dec 2026 vs June 2027) could not be read from the PDF text on 2026-12-05.
- APIC global AES export encryption and password hashing: [UNVERIFIED] (configuration guide not fetched).
- Default TLS versions in the Management Access policy for 6.1: not stated in the pages read.
- Whether FIPS mode must be enabled for the module to be used: the compliance letter does not say.

## Sources

- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (fetched 2026-12-05; last updated 2026-11-04)
- https://www.cisco.com/c/dam/en_us/solutions/industries/government/security_certification/pdfs/apic-aci-v6-1-nternal-compliance-letter.pdf (fetched 2026-12-05; letter dated 2025-06-16)
- https://blogs.cisco.com/developer/post-quantum-key-exchange-on-cisco-routers-ipsec-series-part-9 (fetched 2026-12-04 by the `ipsec` skill pass)
