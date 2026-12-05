# PAN-OS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running PAN-OS release.

## Storage encryption

- A master key encrypts private keys and passwords in the configuration (Device > Master Key and Diagnostics). AES-256-GCM master-key encryption with a unique key per device is documented from 10.2, with a configurable encryption level (located via search, not fetched).
- The master key can itself be encrypted by an HSM ("Encrypt and Refresh Master Keys Using an HSM"), and Panorama can manage the master key of managed firewalls (located via search, not fetched).
- The master key does not sync between HA peers (this skill's `architecture.md`): set it identically on both, and rotate it before it expires.
- Private keys of decryption forward-trust CAs and server certificates can be kept on an HSM (Secure Keys with a Hardware Security Module, located via search).

## Transport encryption

- Data plane: IPsec (IKEv1/IKEv2), GlobalProtect (TLS and IPsec), SSL Forward Proxy and Inbound Inspection decryption; the Security Processor offloads TLS/IPsec crypto.
- Management: web UI, XML/REST API and Panorama-to-firewall links over TLS; SSH for CLI. Quantum-safe management TLS on NGFW and Panorama from 12.1.
- Default TLS versions for management and GlobalProtect are not stated in the pages read.

## Post-quantum status

- RFC 8784 PQ PPKs (11.1+), RFC 9370/9242 hybrid IKEv2 with ML-KEM additional key exchanges (site-to-site PQC VPN: 11.2, 12.1+), PQC detection and control (10.2+), PQC decryption, cipher translation, crypto agility, quantum-safe management TLS and QKD (12.1+). ML-DSA certificates not documented.
- Hardware: "Quantum-Ready" covers PA-400, PA-1400, PA-3400, PA-5400, other Gen5 models and VM-Series; PA-5500 is "Quantum-Optimized" for higher PQC performance (not a stated requirement).
- Read `pqc-security.md` for the matrix, configuration and verification.

## Actions

1. Set a unique master key (AES-256-GCM level) on every firewall and Panorama, HSM-protected where available, and track its expiry.
2. Convert IKE gateways to IKEv2 only and add ML-KEM additional key exchanges (11.2+) or PPKs (11.1+) with PQ-capable peers.
3. On pre-12.1 releases, decide per policy whether to block or no-decrypt PQ TLS (PQC detection and control, 10.2+).
4. Plan 12.1 for PQC decryption and quantum-safe management TLS.
5. Keep decryption CA keys on an HSM.

## Verification gaps

- Master-key pages were located via search only; default management/GlobalProtect TLS versions and FIPS status of ML-KEM are not stated (2026-12-05).

## Sources

- https://docs.paloaltonetworks.com/network-security/quantum-security/administration/quantum-security-concepts/support-for-quantum-features (fetched 2026-12-05)
- https://docs.paloaltonetworks.com/pan-os/10-2/pan-os-admin/certificate-management/master-key-encryption/unique-master-key-encryptions-for-aes-256-gcm (located via search 2026-12-05, not fetched)
- https://docs.paloaltonetworks.com/ngfw/administration/certificate-management/master-key-encryption/configure-master-key-encryption-level (located via search 2026-12-05, not fetched)
- https://docs.paloaltonetworks.com/pan-os/10-1/pan-os-admin/certificate-management/secure-keys-with-a-hardware-security-module/encrypt-a-master-key-using-an-hsm/encrypt-the-master-key (located via search 2026-12-05, not fetched)
- https://docs.paloaltonetworks.com/panorama/administration/manage-firewalls/manage-the-master-key-from-panorama (located via search 2026-12-05, not fetched)
