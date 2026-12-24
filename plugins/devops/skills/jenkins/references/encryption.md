# Jenkins Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: how credentials are encrypted in `JENKINS_HOME`, backup handling of `secrets/`, controller/agent transport, JDK-dependent PQ status.

## Storage encryption

- **Credentials and other secrets** (`credentials.xml`, job configs holding `hudson.util.Secret` values) are encrypted on disk with **AES in CBC mode, PKCS#5 padding and random IVs**. Each confidential key is a file in `$JENKINS_HOME/secrets/` named by its id (`hudson.util.Secret` for generic secrets), itself wrapped by `secrets/master.key`.
- **`secrets/master.key` is stored unencrypted.** Anyone who can read `JENKINS_HOME` can decrypt every credential; the encryption only protects copies of config files that leave without the key directory. Key size is not stated in the docs.
- Restrict `secrets/` to the controller's OS user (`chmod 0700`). Jenkins recommends excluding `secrets/` from backups, and protecting backups anyway, because other files still expose secrets.
- Build logs, workspaces and artifacts are plain files on controller/agent disks: rely on volume encryption and the Credentials Binding masking.

## Transport encryption

- **UI/API/WebSocket agents**: HTTPS, usually terminated at a reverse proxy; if the controller terminates TLS itself, it is the JDK's JSSE.
- **Inbound TCP agents**: TLS using the controller's instance identity key; **SSH build agents** and the SSH CLI use Java SSH libraries bundled by plugins, not system OpenSSH.
- **Controller outbound** (SCM, update center, cloud APIs): JSSE.
- **Pipeline `sh`/`bat` steps**: the agent OS's OpenSSH/OpenSSL/CLIs.

## Post-quantum status

- JSSE negotiates hybrid `X25519MLKEM768` only on JDK 27+ or 25.0.5+ (JEP 527); JDK 24, and 25 before 25.0.5, have ML-KEM/ML-DSA APIs (JEP 496/497) but keep TLS classical.
- The practical PQ path today is a reverse proxy on OpenSSL 3.5+ or a cloud LB PQ policy, plus WebSocket agents behind it.
- Credentials at rest are AES (symmetric; not a quantum priority). Plugin/update-center signatures and SSH agent KEX remain classical [UNVERIFIED].
- Full exposure inventory and configuration: `references/pqc-security.md`.

## Actions

1. Treat `JENKINS_HOME/secrets/` as a crown jewel: 0700, separate encrypted backup, never in the same archive as `credentials.xml`.
2. Terminate UI, API and WebSocket agent traffic on a PQ-capable proxy (TLS 1.3); keep the controller's HTTP port on localhost.
3. Prefer WebSocket agents; close or firewall the TCP inbound agent port.
4. Never set `jdk.tls.namedGroups` to a classical-only list; it blocks the hybrid on JDK 27+ and 25.0.5+.
5. Use short-lived OIDC/Vault credentials in pipelines instead of long-lived stored secrets.

## Verification gaps

- AES key size for confidential keys and the wrapping scheme for `master.key`: not stated in the page fetched 2026-12-05.
- Jenkins Java support policy for a JEP 527 JDK: not checked.

## Sources

- Jenkins developer docs, Storing Secrets: https://www.jenkins.io/doc/developer/security/secrets/ (fetched 2026-12-05)
- Jenkins docs, Credentials: https://www.jenkins.io/doc/book/security/credentials/ (located via search 2026-12-05, not fetched)
- Jenkins docs, Backing-up/Restoring Jenkins: https://www.jenkins.io/doc/book/system-administration/backing-up/ (located via search 2026-12-05, not fetched)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
- OpenJDK JEP 496 / 497: https://openjdk.org/jeps/496 , https://openjdk.org/jeps/497 (fetched 2026-12-04 by an earlier agent)
