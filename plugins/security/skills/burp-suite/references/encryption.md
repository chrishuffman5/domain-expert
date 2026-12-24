# Burp Suite Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Burp Suite Professional/Community:** project files, the Burp CA private key, and stored client certificates are local files. No at-rest encryption is stated. Treat project files as sensitive: they hold full captured requests and responses, including credentials and session tokens.
- **Burp Suite DAST (Enterprise), self-hosted:** ships with an embedded H2 database. Use an external database for production. No at-rest encryption of the database, scan data or stored scan credentials is stated. Encrypt the database host or managed database yourself.
- Burp Suite DAST cloud: no at-rest statement found in the pages read.

## Transport encryption

- **Burp Pro proxy:** Burp terminates the client's TLS with a per-host certificate signed by the Burp CA, then opens a second TLS connection upstream. Each leg negotiates separately.
- **Upstream TLS (project setting):** use all protocols and ciphers your Java runtime supports, use Java defaults, or choose custom protocols and ciphers. Other options cover unsafe renegotiation, session resumption, client certificates per host (PKCS#12 or PKCS#11 tokens) and extra trusted CAs. User-level Java settings can re-enable algorithms blocked by Java security policy and disable SNI. The TLS stack is the bundled Java runtime.
- **Burp Suite DAST web front end:** TLS is optional ("recommended for production"). It defaults to port 8080 for HTTP or 8443 for HTTPS, with a password-protected PKCS#12 certificate that has a SAN (`.pfx` not supported).
- DAST server to scanning machines and to the external database: encryption not stated in the pages read.

## Post-quantum status

- PortSwigger states no PQC support and does not report named groups or key exchange in its TLS settings, as of 2026-12-05.
- Burp's upstream handshake reflects the bundled JDK. Hybrid ML-KEM in JDK TLS is on by default in JDK 27+ and 25.0.5+ (JEP 527); on an older bundled JDK, Burp's client does not offer ML-KEM. Never use Burp to judge a server's PQ support.

## Actions

1. Enable TLS on the Burp Suite DAST front end with a CA-issued PKCS#12 certificate; never leave production on 8080/HTTP.
2. Encrypt disks that hold Burp project files and the DAST database, and delete old project files after engagements.
3. Generate a fresh Burp CA per tester or engagement and remove it from test devices afterwards; protect the exported CA key.
4. Avoid "enable blocked algorithms" and unsafe renegotiation except for a specific legacy target.
5. Measure PQ outside the proxy with `openssl s_client -groups X25519MLKEM768` (OpenSSL 3.5+).

## Verification gaps

- At-rest encryption of project files, the DAST database and stored scan credentials: not stated as of 2026-12-05.
- TLS between DAST server, scanning machines and database; bundled JDK version per Burp release: not stated in the pages read.

## Sources

- https://portswigger.net/burp/documentation/desktop/settings/network/tls (fetched 2026-12-05)
- https://portswigger.net/burp/documentation/dast/setup/self-hosted/standard/standard-install-prerequisites (fetched 2026-12-05)
- https://portswigger.net/burp/documentation/enterprise/setup/standard/setup-external-database (located via search 2026-12-05, not fetched)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
