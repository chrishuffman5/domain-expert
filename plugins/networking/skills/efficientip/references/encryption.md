# EfficientIP SOLIDserver Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: EfficientIP's product documentation is not public, so most appliance-level claims below are [UNVERIFIED]; confirm with EfficientIP support or the admin guide for your SOLIDserver release.

## Storage encryption

- Public EfficientIP material (2026 SOLIDserver DDI datasheet, rev C-260708) lists a "Hardened Operating System" and "Embedded stateful firewall" but makes no statement on database, backup or disk encryption, HSM support or FIPS/Common Criteria certification.
- The appliance database holds the IPAM inventory, DNS zones, DHCP config, DNSSEC private keys, TSIG secrets and API/user credentials, and is replicated to the HA secondary. Encryption of that database and of backup archives is [UNVERIFIED].
- Cloud DDI (SaaS): EfficientIP's at-rest statement and any customer-managed key option were not located [UNVERIFIED].
- DNSSEC: SOLIDserver automates zone signing and key rollover (datasheet); algorithms and key storage location are not named.

## Transport encryption

- **GUI and REST API**: HTTPS (`https://<solidserver>/rest/`); credentials in `X-IPM-Username`/`X-IPM-Password` headers (Base64, not encryption) or signed API tokens (8.4+). Supported TLS versions, ciphers and how to replace the appliance certificate are not stated in public pages [UNVERIFIED].
- **Appliance-to-appliance** (HA replication, management of remote DNS/DHCP servers): protocol and encryption not stated publicly [UNVERIFIED]. Keep these links on a management network.
- **DNS**: plain DNS on 53 by default; EfficientIP markets DoH for remote-worker protection (solution overview), but DoT/DoH listener configuration and TLS details for SOLIDserver are [UNVERIFIED]. Zone transfers use TSIG (HMAC) for authentication, not encryption.
- **Automation clients** (Python SOLIDserver library, Ansible, Terraform) inherit their own TLS stack: verify the appliance certificate, never disable verification.

## Post-quantum status

- No EfficientIP PQC statement or roadmap located on efficientip.com as of 2026-12-05; treat GUI/API, replication and DoH/DoT as classical.
- PQ for automation traffic depends on both the appliance TLS stack (unknown) and the client (OpenSSL 3.5+, Go 1.24+ with go.mod `go` >= 1.24).
- No ML-DSA-44 DNSSEC (algorithm 18) support documented; keep ECDSA P-256.

## Actions

1. Keep GUI/API and HA replication on an isolated management network, or behind a PQ-capable VPN/proxy.
2. Use API tokens or scoped service accounts for automation; never embed admin credentials in scripts.
3. Encrypt and access-control exported backups yourself until EfficientIP documents backup encryption.
4. Ask EfficientIP for: TLS versions/ciphers, replication encryption, database/backup encryption, FIPS status, and PQC/CNSA 2.0 roadmap.
5. Use TSIG HMAC-SHA256+ on all zone transfers.

## Verification gaps

- Not stated on any public EfficientIP page reached: TLS versions, at-rest encryption, replication crypto, FIPS/CC certification, HSM support, DoT support, PQC.

## Sources

- https://efficientip.com/wp-content/uploads/2022/11/ds-SOLIDserver-DDI-EN-260710.pdf (SOLIDserver DDI datasheet, rev C-260708; fetched 2026-12-05)
- https://efficientip.com/wp-content/uploads/2022/11/SO-DOH-Remote-User-EN.pdf (DoH remote-user solution overview; located via search 2026-12-05, not fetched)
- https://efficientip.com/solutions/solidserver-api-for-it-automation/ (located via search 2026-12-05, not fetched)
