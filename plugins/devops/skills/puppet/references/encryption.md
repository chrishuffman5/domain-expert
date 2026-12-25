# Puppet Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: where Puppet keeps secrets (catalogs, Hiera, PuppetDB, CA), agent/server/PuppetDB TLS settings, PQ status of the JVM and agent TLS stacks.

## Storage encryption

- Puppet has no built-in at-rest encryption for its data: catalogs, reports and facts in PuppetDB (PostgreSQL), cached catalogs on agents, and the CA directory (`ssldir`, CA private key) rely on host disk/database encryption and file permissions.
- **hiera-eyaml** encrypts individual Hiera values with PKCS7 (public-key) so they can live in Git; values are decrypted on the server at compile time and then travel in the catalog. Ciphertext in Git history is a harvest-now-decrypt-later target.
- Prefer Deferred functions that fetch secrets on the agent at runtime so they are never compiled into catalogs or stored in PuppetDB.
- Protect the CA private key like a root key: it signs every agent certificate.

## Transport encryption

- Every agent-to-server call (port 8140) is mutual TLS using certificates from Puppet's own CA; Puppet Server to PuppetDB (8081) is also mTLS.
- **Puppet Enterprise**: TLSv1.3 and TLSv1.2 are enabled by default (`puppet_enterprise::master::puppetserver::ssl_protocols`, default `["TLSv1.3", "TLSv1.2"]`), set in Hiera or the PE Infrastructure node group; TLSv1/1.1 are off unless manually enabled. Never re-enable them.
- No named-groups (key exchange) setting is documented; Puppet Server and PuppetDB inherit the JVM's JSSE defaults (`jdk.tls.namedGroups`).
- The agent side is Ruby `openssl` linked against the OpenSSL bundled in puppet-agent.
- Open source Puppet Server sets protocols in `webserver.conf` (`ssl-protocols`, `cipher-suites`) [UNVERIFIED for current release; page not fetched this pass].

## Post-quantum status

- No Puppet PQC statement as of 2026-12-05. Server/PuppetDB TLS gets hybrid ML-KEM only on JDK 27+ or 25.0.5+ (JEP 527); PE 2026.0.3 and 2025.12.3 ship Java 21 (2023.8.15 ships 17), so PE servers stay classical. The agent needs bundled OpenSSL 3.5+: puppet-agent 9.x has it, 8.x bundles 3.0. Both ends must agree, so treat 8140 as classical.
- The Puppet CA issues classical certificates; no ML-DSA CA.
- Full inventory, configuration and verification commands: `references/pqc-security.md`.

## Actions

1. Keep TLS 1.3 enabled (PE default) and never set a classical-only `jdk.tls.namedGroups`.
2. Move high-value secrets out of catalogs (Deferred lookups on the agent) and out of hiera-eyaml; rotate anything already committed.
3. Encrypt PuppetDB's PostgreSQL storage and server/agent disks; restrict `ssldir` permissions.
4. Keep 8140/8081 on a management network.
5. Write a CA re-key runbook now; it is the long pole for any future PQ certificate migration.

## Verification gaps

- No documented TLS named-groups setting in PE (checked 2026-12-05).
- Java shipped with Puppet Core (non-PE) Puppet Server 9 packages not checked [UNVERIFIED].

## Sources

- https://help.puppet.com/pe/current/topics/component_versions_in_recent_pe_releases.htm (read 2026-12-25)
- https://help.puppet.com/core/current/Content/PuppetCore/PuppetReleaseNotes/release_notes_puppet_x-9-0-0.htm (read 2026-12-25)
- https://help.puppet.com/pe/2023.8/topics/configuring_ssl_protocols.htm (fetched 2026-12-05)
- https://help.puppet.com/pe/2023.8/topics/ciphers-reference.htm (located via search 2026-12-05, not fetched)
- https://help.puppet.com/core/current/Content/PuppetCore/server/config_file_webserver.htm (located via search 2026-12-05, not fetched)
- https://openjdk.org/jeps/527 (JVM runtime vendor; fetched 2026-12-04 by an earlier agent)
