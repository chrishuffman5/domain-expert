# Black Duck Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Self-hosted Black Duck SCA (Docker Swarm / Kubernetes):** "secrets encryption" gives at-rest encryption of critical data, keyed from a secret that the orchestration environment provisions to the installation. The sub-points below come from Black Duck product help read on a legacy Synopsys-hosted instance pending vetting [UNVERIFIED]:
  - Covers SCM integration OAuth tokens, SCM provider OAuth client secrets, LDAP credentials, SAML private signing certificates and RSA keys. It does not cover the whole database.
  - Off unless you set `BLACKDUCK_CRYPTO_ENABLED=true` (`blackduck-config.env` in current Docker Swarm files). Once enabled it **can never be disabled**.
  - Three symmetric keys come from orchestrator secrets `crypto-root-seed`, `crypto-backup-seed` and `crypto-prev-seed`; backup and previous seeds are used only during rotation.
- The PostgreSQL database (bundled or external) and scan/BOM data: no at-rest encryption is stated. Use volume or managed-database encryption, and encrypt the orchestrator's secret store (etcd or Swarm raft).
- Keep a copy of the root seed outside both the orchestrator and the backups; without it encrypted secrets are lost.
- Hosted Black Duck SCA: no at-rest statement found in the pages read.

## Transport encryption

- The web UI and API are served over HTTPS on port 443 through NGINX. The read-only reporting database port is 55436 (PostgreSQL).
- Detect and the scan client talk to the server over HTTPS (`--blackduck.url=https://...`). Never disable Detect's certificate validation in production; import the server's CA into the client trust store instead.
- TLS versions, cipher suites, and how to replace the default web server certificate: not stated in the pages read.

## Post-quantum status

- Black Duck's Cryptography tab lists the algorithms found in each component version, with key-length categories and weakness flags. That is input for a CBOM, not PQ readiness of the product.
- No PQC statement for Black Duck's own TLS or secrets encryption, and no quantum-safe policy or CycloneDX CBOM export, in the pages read as of 2026-12-05.

## Actions

1. Enable secrets encryption on self-hosted installs and store the root seed offline and separate from backups.
2. Encrypt the PostgreSQL volume (or use an encrypted managed PostgreSQL) and the orchestrator's secret store.
3. Put a trusted certificate on the NGINX web server and keep Detect certificate validation on.
4. Restrict port 55436 to reporting hosts, or close it.
5. Use the Cryptography/encryption data as the dependency half of a crypto inventory (see the PQC section in SKILL.md).

## Verification gaps

- At-rest encryption of the main database and of hosted (SaaS) tenants; secrets-encryption algorithm: not stated in the pages read as of 2026-12-05.
- Web server TLS versions and ciphers: not stated in the network requirements page as of 2026-12-05.
- The detailed secrets-encryption and Cryptography help pages were read on a legacy Synopsys-hosted help instance; equivalent `docs.blackduck.com` URLs were not confirmed.

## Sources

- https://docs.blackduck.com/r/blackduck/2024.10/black-duck-documentation/configuring-secrets-encryption-in-black-duck.html (fetched 2026-12-05)
- https://docs.blackduck.com/r/blackduck/latest/black-duck-documentation/network-requirements.html (fetched 2026-12-05)
- https://docs.blackduck.com/r/blackduck/latest/black-duck-documentation/black-duck-on-premise-architecture-overview.html (located via search 2026-12-05, not fetched)
