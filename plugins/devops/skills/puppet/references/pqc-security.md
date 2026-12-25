# Puppet: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Puppet runs its **own PKI**: Puppet Server includes a certificate authority that signs every agent certificate, and all agent-to-server traffic (port 8140) is mutual TLS. Two TLS stacks meet on that link:

- **Puppet Server and PuppetDB** run on the JVM, so their TLS is the **JDK's JSSE**. Hybrid ML-KEM in JSSE is on by default in JDK 27+ and 25.0.5+ (JEP 527).
- **puppet-agent** is Ruby using the `openssl` extension, linked against the OpenSSL bundled in the puppet-agent package: 3.0 in 8.x, 3.5 in 9.x. OpenSSL 3.5+ offers `X25519MLKEM768` by default.

Both ends must support the same hybrid group or the session is classical. No Puppet (Perforce) PQC statement or roadmap was found as of 2026-12-05 (PE SSL protocols page checked; it does not mention PQC or named groups).

## Quantum exposure inventory

| Channel | Crypto | Quantum risk | Priority |
|---|---|---|---|
| Agent <-> Puppet Server (8140): facts, catalogs, file content, reports | mTLS, ECDHE key exchange | Harvest-now-decrypt-later (HNDL) of catalogs, which often contain rendered secrets (passwords, keys, Hiera data) | **Urgent**: key exchange |
| Puppet Server / compilers <-> PuppetDB (8081) | mTLS (JSSE both ends) | HNDL of facts, catalogs, reports | Urgent |
| Puppet CA (root and optional intermediate) and agent certificates | RSA signatures [UNVERIFIED default key type/size; check `keylength`] | Forgery once a CRQC exists; CA is long-lived (`ca_ttl`) | Medium, but long lead time to re-key a fleet |
| hiera-eyaml (PKCS7 encryptor) values committed to Git | Public-key encryption (RSA) of each value [UNVERIFIED key size default] | **HNDL of every encrypted value in Git history** | **Urgent**: stored ciphertext |
| Bolt over SSH / WinRM | Ruby SSH library / WinRM HTTPS [UNVERIFIED KEX support] | HNDL of task payloads | Urgent |
| r10k / Code Manager -> Git, Forge downloads | Git (OpenSSH/HTTPS), Ruby TLS | HNDL of private modules | High |
| Puppet Enterprise console / RBAC tokens | TLS at the console front end | HNDL of tokens | High |

## Vendor PQC status (inherited)

- **JSSE (Puppet Server, PuppetDB)**: JEP 527 adds `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024` for JSSE, with `X25519MLKEM768` first by default and `jdk.tls.namedGroups` controlling the list. It shipped in JDK 27 (2026-09-15) and was backported to OpenJDK 25.0.5 (2026-10-20), on by default in both. JDK 21 and 17 have no hybrid TLS in current releases (Oracle plans backports for the first half of 2027). JDK 24's JEP 496/497 add ML-KEM/ML-DSA APIs only, so JDK 17 and 21 servers, and 25 before 25.0.5, stay classical in TLS. Sources: JEP 527, JEP 496, JEP 497.
- **Puppet Server on a JEP 527 JDK**: JDK 27+ and 25.0.5+ have it; check the Java your release ships first: PE 2026.0.3 and 2025.12.3 ship Java 21, PE 2023.8.15 ships Java 17.
- **Agent side**: OpenSSL 3.5 adds ML-KEM and `X25519MLKEM768` as a default key share. The puppet-agent package vendors its own OpenSSL, so the OS version does not matter: Puppet 9.0.0 ships OpenSSL 3.5 with `X25519MLKEM768` in the TLS defaults; 8.x agents ship 3.0. Sources: Puppet 9.0.0 release notes, PE component versions.
- **Puppet webserver TLS settings**: Puppet Enterprise enables TLSv1.3 and TLSv1.2 by default via `puppet_enterprise::master::puppetserver::ssl_protocols` (default `["TLSv1.3", "TLSv1.2"]`); open source `webserver.conf` uses `ssl-protocols` / `cipher-suites` [UNVERIFIED exact keys in your release]. No documented setting for TLS named groups, so the JVM default/`jdk.tls.namedGroups` applies. Source: PE "Configure SSL protocols".
- **PQC certificates**: no ML-DSA CA or agent certificates in Puppet [UNVERIFIED]. Puppet's CA is private, so PQ certificate support depends only on Puppet and both TLS stacks.

## Configuration

**1. Server side (when Puppet Server/PuppetDB run on a vendor-supported JDK 27+ or 25.0.5+):** leave the named groups at the JDK default, or set the hybrid first in the service's Java args (`/etc/sysconfig/puppetserver` or `/etc/default/puppetserver`):

```bash
JAVA_ARGS="... -Djdk.tls.namedGroups=X25519MLKEM768,x25519,secp256r1,secp384r1"
```

Never set a classical-only `jdk.tls.namedGroups` list; it silently disables the hybrid.

**2. Allow TLS 1.3** (PE default; open source `webserver.conf` `ssl-protocols: [TLSv1.3, TLSv1.2]` during migration). Hybrid groups do not exist in TLS 1.2.

**3. Agent side:** upgrade to puppet-agent 9.x (or OpenVox agent 9.x), which bundles OpenSSL 3.5.

**4. Interim front door:** if the server JDK cannot be upgraded, terminate agent TLS on a PQ-capable proxy only if your Puppet version supports client-cert passthrough via headers (`allow-header-cert-info`) [UNVERIFIED for your release]; otherwise keep 8140 on an isolated management network.

**5. Replace hiera-eyaml PKCS7 values** for high-value secrets with runtime lookups (for example a Vault/OpenBao Hiera backend or Deferred functions that fetch on the agent over hybrid TLS), and rotate anything already committed.

## Verification

```bash
# Server JVM and agent OpenSSL
java -version                                                    # on the Puppet Server host (needs a JEP 527 JDK)
/opt/puppetlabs/puppet/bin/openssl version                       # agent's bundled OpenSSL (3.5+ needed)
/opt/puppetlabs/puppet/bin/ruby -ropenssl -e 'puts OpenSSL::OPENSSL_LIBRARY_VERSION'

# What Puppet Server offers (OpenSSL 3.5+ client, agent cert for mTLS)
openssl s_client -connect puppet.example.com:8140 -tls1_3 -groups X25519MLKEM768 \
  -cert  $(puppet config print hostcert) -key $(puppet config print hostprivkey) \
  -CAfile $(puppet config print localcacert) </dev/null 2>&1 | grep -i group
# Expect: Negotiated TLS1.3 group: X25519MLKEM768 ; a handshake failure means no ML-KEM on the server

# CA inventory: algorithm, size, and lifetime of the CA and agent certs
openssl x509 -in $(puppet config print localcacert) -noout -text | grep -E 'Public Key Algorithm|Public-Key|Not After'
puppet config print ca_ttl keylength --section server
```

## Interim hardening

- Treat catalogs as secrets in transit: minimize secrets compiled into catalogs; prefer Deferred lookups executed on the agent.
- Keep the agent-to-server and server-to-PuppetDB links on a segmented management network.
- Enforce TLS 1.3 where every agent supports it, so the hybrid path is available as soon as both stacks gain it.
- Plan a CA rotation runbook now (new CA, cross-signing or staged re-enrollment with `puppet ssl clean` / `puppet ssl bootstrap`); re-keying the fleet is the long pole for any future ML-DSA migration. Shorten agent certificate lifetimes where feasible.
- Inventory every hiera-eyaml key pair and every repository that holds eyaml ciphertext.

## Gaps and roadmap

- No Puppet PQC roadmap found [UNVERIFIED].
- JSSE hybrid TLS needs JDK 27+ or 25.0.5+ (JEP 527); agents need 9.x (OpenSSL 3.5); PE 2026.0.3 still ships Java 21.
- No ML-DSA Puppet CA [UNVERIFIED].
- Bolt SSH KEX support [UNVERIFIED].

## Sources

- Puppet 9.0.0 release notes: https://help.puppet.com/core/current/Content/PuppetCore/PuppetReleaseNotes/release_notes_puppet_x-9-0-0.htm (read 2026-12-25)
- PE component versions: https://help.puppet.com/pe/current/topics/component_versions_in_recent_pe_releases.htm (read 2026-12-25)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
- OpenJDK JEP 496 (ML-KEM) and JEP 497 (ML-DSA): https://openjdk.org/jeps/496 , https://openjdk.org/jeps/497 (fetched 2026-12-04 by an earlier agent)
- OpenSSL 3.5 release notes: https://openssl-library.org/news/openssl-3.5-notes (located via search 2026-12-04 by an earlier agent, not fetched)
- Puppet Enterprise, Configure SSL protocols: https://help.puppet.com/pe/2023.8/topics/configuring_ssl_protocols.htm (fetched 2026-12-05)
- NIST FIPS 203 (ML-KEM) and FIPS 204 (ML-DSA): https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final (standards)
- NIST IR 8547 (transition timeline): https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04 by an earlier agent)
