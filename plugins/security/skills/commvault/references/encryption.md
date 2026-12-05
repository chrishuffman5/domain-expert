# Commvault Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your CommCell's feature release.

## Storage encryption

- Software encryption algorithms: AES (Rijndael) 128/256, Blowfish 128/256, Twofish 128/256, Serpent 128/256, GOST 256, 3-DES 192. Uses AES-NI when the client CPU supports it. Default algorithm and default on/off are not stated on the page read; use AES-256.
- **Key hierarchy:** one data encryption key (DEK) per client and storage policy copy. The DEK is encrypted with the public part of the storage pool's key encryption key (KEK), an **RSA 3072-bit** key pair, and stored in the CommServe database. A master key encrypts the KEK's private part (AES Key Wrap).
- Without a third-party KMS the software generates the master key and keeps it, scrambled, in the CommServe database. With a third-party KMS (SafeNet named as an example) the CommServe stores only the key ID. KMIP servers can be added (SaaS docs, located via search).
- The CommServe sends the DEK to the client protected by the client network password; "Via Media Password" can also store keys on media.
- Commvault Cloud SaaS: cloud libraries on Azure Blob Storage with Azure's AES-256 storage encryption; data encrypted "in flight and at rest".
- Hardware (drive) encryption is a separate option; compare before mixing.

## Transport encryption

- CommCell components (CommServe, MediaAgent, clients) communicate with per-client certificates; network topologies and firewall tunnels carry traffic. Protocol versions for CVD traffic are not stated on the pages read.
- Web console / Command Center (Tomcat): Commvault's recommended cipher list includes TLS 1.2 suites and the three TLS 1.3 suites (AES-128-GCM, AES-256-GCM, CHACHA20-POLY1305); defaults are not stated. Adjust per "Configuring the SSL Connector for Tomcat Server".
- PQC mode (fresh CommCells, CPR 2024 / 11.36+): `sPostQuantumKEM` = `kyber1024`, `sPostQuantumCerts` = `dilithium3`.

## Post-quantum status

- Commvault supports CRYSTALS-Kyber, Dilithium, SPHINCS+ and FALCON since August 2024 and added HQC on 2025-06-09 for CPR 2024 (11.36)+ to "fortify network tunnels" (Commvault press release). Documented setup is the two CommServe settings above, fresh installs only, default not stated.
- At-rest key wrapping uses RSA 3072 KEKs: quantum-vulnerable for anyone who obtains the CommServe database. Details: `references/pqc-security.md`.

## Actions

1. Turn on AES-256 encryption for every storage pool/copy holding long-retention data.
2. Move the master key to an external KMS (KMIP or vendor KMS) so the CommServe database alone cannot unwrap keys; protect CommServe DB backups as key material.
3. Decide on PQC before building a CommCell; apply the PQC settings before installing any client.
4. Restrict the Tomcat connector to TLS 1.2+ using Commvault's recommended cipher list.
5. Ask Commvault for the protocol versions and groups used by CVD/firewall-tunnel traffic and whether KEK wrapping will move off RSA.

## Verification gaps

- Default encryption state and algorithm; TLS versions for component (CVD) traffic; default Tomcat protocols; whether PQC mode changes KEK wrapping: not stated on the pages read (2026-12-05).

## Sources

- https://documentation.commvault.com/v11/commcell-console/supported_algorithms_for_software_encryption.html (fetched 2026-12-05)
- https://documentation.commvault.com/v11/commcell-console/commvault_management_of_encryption_keys.html (fetched 2026-12-05)
- https://documentation.commvault.com/saas/adding_key_management_interoperability_protocol_server.html (located via search 2026-12-05, not fetched)
- https://docs.commvault.com/v11/software/security_and_compliance.html (fetched 2026-12-05)
- https://documentation.commvault.com/11.42/commcell-console/ciphers_for_ssl_connector_for_tomcat_server.html (fetched 2026-12-05)
- https://documentation.commvault.com/v11/software/enabling_post_quantum_cryptography.html (fetched 2026-12-05)
- https://www.commvault.com/news/commvault-unveils-new-post-quantum-cryptography-capabilities-to-help-customers-protect-data-from-a-new-generation-of-security-threats (fetched 2026-12-05)
