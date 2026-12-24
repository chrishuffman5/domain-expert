# Jenkins: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Jenkins is a Java application. Every TLS connection the controller terminates or initiates (built-in HTTPS, WebSocket agents, inbound TCP agents, outbound calls to Git hosts, registries, cloud APIs) uses the **JDK's JSSE**, so hybrid ML-KEM TLS depends on the JDK version. SSH-based features use Java SSH libraries bundled by plugins, not the system OpenSSH. Shell steps on agents (`sh 'git ...'`, `ssh`, `curl`) use the agent's OS tools. No Jenkins project PQC statement or roadmap was found as of 2026-12-04 (no web fetch was made in this pass).

## Quantum exposure inventory

| Channel | Crypto | Quantum risk | Priority |
|---|---|---|---|
| Browsers / API clients -> controller (HTTPS, usually via a reverse proxy) | TLS at the proxy or JSSE | Harvest-now-decrypt-later (HNDL) of API tokens, credentials entered in the UI, build logs | Urgent: key exchange |
| Inbound agents (TCP agent port, JNLP4 protocol) | TLS using the controller instance identity key [UNVERIFIED details] | HNDL of everything sent to agents: workspaces, injected credentials | **Urgent** |
| WebSocket agents (`-webSocket`) | HTTPS through the same front end as the UI | HNDL; but inherits the proxy's PQ support | Urgent; easiest to fix |
| SSH build agents (SSH Build Agents plugin) and Jenkins CLI over SSH | Java SSH libraries in plugins/modules | HNDL; PQ KEX support not found [UNVERIFIED] | Urgent |
| Pipeline `sh`/`bat` steps (`git`, `ssh`, `scp`, `curl`, cloud CLIs) on agents | Agent OS OpenSSH / OpenSSL / CLI runtimes | HNDL of deploy traffic and secrets | Urgent; fix on agent images |
| Controller -> SCM, update center, plugin downloads, cloud APIs | JSSE | HNDL of source and tokens | High |
| Credentials store (`credentials.xml`, `secrets/master.key`, `hudson.util.Secret`) | AES-CBC (PKCS#5 padding, random IVs) per confidential key, keys wrapped by an unencrypted `secrets/master.key` (Jenkins "Storing Secrets" docs; key size not stated) | Not a quantum target at 256-bit; theft of `JENKINS_HOME` is the real risk | Low |
| Update-center metadata and plugin signatures, artifact signing in pipelines (GPG, cosign) | Classical signatures | Forgery later; long-lived supply-chain keys | Medium |

## Vendor PQC status (inherited)

- **JEP 527** "Post-Quantum Hybrid Key Exchange for TLS 1.3" adds `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`, with `X25519MLKEM768` **first in the default named-group list**, configured with the `jdk.tls.namedGroups` system property. It shipped in JDK 27 (2026-09-15) and was backported to OpenJDK 25.0.5 (2026-10-20), on by default in both. JDK 21 and 17 have no hybrid TLS in current releases (Oracle plans backports for the first half of 2027). Source: JEP 527.
- **JDK 24**: JEP 496 (ML-KEM) and JEP 497 (ML-DSA) add primitive APIs only; JSSE TLS stays classical until JDK 27+ or 25.0.5+ (JEP 527). JDK 25 before 25.0.5 therefore does **not** negotiate hybrid TLS. Sources: JEP 496, JEP 497, JEP 527.
- **Jenkins on a JEP 527 JDK**: JDK 27+ and 25.0.5+ have it; check the Jenkins Java support policy before planning on it [UNVERIFIED]. Realistically, the PQ path for HTTP/WebSocket traffic today is a reverse proxy.
- **Reverse proxies**: nginx/HAProxy/Apache linked against OpenSSL 3.5+ offer `X25519MLKEM768` by default; AWS LBs need a PQ policy (`ELBSecurityPolicy-TLS13-*-PQ-2025-09`); GCP load balancers are PQ by default since October 2026; Azure Front Door PQ default [UNVERIFIED: no Microsoft source cited]. Sources: OpenSSL 3.5 notes, AWS PQ TLS docs, Cloud Load Balancing post-quantum TLS docs.
- **Agents' OS tools**: OpenSSH 10.0 defaults to `mlkem768x25519-sha256`; RHEL 10.1+ includes PQ in the DEFAULT crypto policy, RHEL 9.7 opt-in `DEFAULT:PQ`; Debian 13 / Ubuntu 26.04 [UNVERIFIED for Ubuntu] ship OpenSSL 3.5. Sources: OpenSSH release notes, Red Hat, Debian.
- **Signatures**: no ML-DSA certificate, update-center signing, or SSH key support in Jenkins [UNVERIFIED roadmap].

## Configuration

**1. Put the UI, API, and WebSocket agents behind a PQ-capable proxy.**

```nginx
# nginx built against OpenSSL 3.5+ (X25519MLKEM768 is in the default groups)
server {
  listen 443 ssl;
  ssl_protocols TLSv1.3;                      # hybrid groups are TLS 1.3 only
  # ssl_ecdh_curve X25519MLKEM768:X25519;     # only if you must override; never list classical-only
  location / {
    proxy_pass http://127.0.0.1:8080;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;   # WebSocket agents
    proxy_set_header Connection "upgrade";
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-Proto https;
  }
}
```

**2. Prefer WebSocket agents over the TCP agent port** (`java -jar agent.jar -url https://jenkins.example.com -secret ... -name ... -webSocket`), and disable the TCP inbound port (*Manage Jenkins > Security > Agents*) when no agent needs it. The WebSocket leg then inherits the proxy's hybrid TLS.

**3. If the controller itself runs on JDK 27+ or 25.0.5+ (JEP 527)**, leave `jdk.tls.namedGroups` unset or put the hybrid first:

```bash
JAVA_OPTS="$JAVA_OPTS -Djdk.tls.namedGroups=X25519MLKEM768,x25519,secp256r1,secp384r1"
```

Never set `jdk.tls.namedGroups` to a classical-only list copied from older hardening guides; it disables the hybrid. Inbound agents also need such a JDK to offer it.

**4. Replace SSH build agents with inbound WebSocket agents or cloud agents** for sensitive workloads until the SSH library's KEX list is confirmed PQ.

**5. Fix agent images**: build agents on OpenSSH 10+ and OpenSSL 3.5+ (RHEL 10.1+, Debian 13, Ubuntu 26.04), so pipeline `git`/`ssh`/`curl` steps negotiate hybrid KEX.

## Verification

```bash
java -version                                         # controller and agents (JSSE hybrid needs a JEP 527 JDK)
openssl s_client -connect jenkins.example.com:443 -servername jenkins.example.com \
  -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
# Expect: Negotiated TLS1.3 group: X25519MLKEM768

# JSSE handshake debug on the controller (very verbose; use briefly)
JAVA_OPTS="-Djavax.net.debug=ssl:handshake" ... 2>&1 | grep -i 'named group\|key_share'

# Inside a pipeline, prove what agent tools negotiate
sh 'ssh -V; ssh -Q kex | grep -E "mlkem|sntrup"; openssl version'
sh 'ssh -v -o BatchMode=yes deploy@target true 2>&1 | grep "kex: algorithm"'
```

## Interim hardening

- Terminate all browser, API, and WebSocket traffic at a PQ-capable proxy; restrict the controller's own HTTP port to localhost.
- Keep the TCP agent port closed or firewalled to agent subnets; prefer WebSocket.
- Use short-lived credentials (OIDC/workload identity, Vault dynamic secrets) in pipelines rather than long-lived stored secrets, so harvested traffic expires quickly.
- Protect `JENKINS_HOME` (`secrets/`, `credentials.xml`) as a crown jewel; quantum is not the main risk there.
- Sign release artifacts with KMS-backed keys (cosign/GPG through a KMS) so the algorithm can be swapped when ML-DSA tooling matures.

## Gaps and roadmap

- JSSE hybrid TLS needs JDK 27+ or 25.0.5+ (JEP 527); Jenkins support for such a JDK [UNVERIFIED].
- Inbound TCP agent protocol and SSH agent/CLI KEX remain classical [UNVERIFIED].
- No PQ signatures for update-center metadata or plugins [UNVERIFIED].

## Sources

- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
- OpenJDK JEP 496 (ML-KEM) and JEP 497 (ML-DSA): https://openjdk.org/jeps/496 , https://openjdk.org/jeps/497 (fetched 2026-12-04 by an earlier agent)
- OpenSSH release notes: https://www.openssh.com/releasenotes.html (fetched 2026-12-04 by an earlier agent)
- OpenSSL 3.5 release notes: https://openssl-library.org/news/openssl-3.5-notes (located via search 2026-12-04 by an earlier agent, not fetched)
- Jenkins developer docs, Storing Secrets: https://www.jenkins.io/doc/developer/security/secrets/ (fetched 2026-12-05)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard)
- Platform claims (RHEL crypto policies, AWS ELB and Google Cloud LB post-quantum TLS) are sourced in the os `rhel` and cloud-platforms `aws` / `gcp` skills.
