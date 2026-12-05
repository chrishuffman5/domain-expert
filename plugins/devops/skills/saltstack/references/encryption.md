# Salt Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: Salt's own RSA/AES channel, pillar session keys, optional TLS transports, GPG pillar, PQ exposure of the master-minion link.

## Storage encryption

- Master and minion RSA key pairs live under `pki_dir` (minion default `/etc/salt/pki/minion/`); protect them with file permissions and disk encryption. Salt does not encrypt them at rest.
- Pillar data is not encrypted at rest by Salt; the GPG renderer (`#!yaml|gpg`) lets you keep OpenPGP-encrypted values in Git, decrypted on the master at render time.
- Job cache and returner targets (databases, files) inherit their own storage encryption.

## Transport encryption

- **Master-minion channel**: RSA keys authenticate; an AES key encrypts traffic. The master sends the AES key to each minion encrypted with that minion's public key. All minions share one AES key, except **pillar**, which uses a per-minion AES session key negotiated when pillar is sent.
- The shared AES key rotates every 24 hours by default (`rotate_aes_key`, default True) and when a minion key is deleted or rejected. Encrypted master-minion communication cannot be disabled.
- Pin the master with `master_finger` on minions to block rogue masters; keep `auto_accept: False`.
- **TLS**: the TCP and WebSocket transports accept an `ssl` dict (`certfile`, `keyfile`, `cert_reqs`, `verify_locations`, `verify_flags`; other Python `ssl` options pass through). The TLS docs do not list ZeroMQ, so the default ZeroMQ transport relies on Salt's RSA/AES scheme alone.
- salt-ssh uses OpenSSH; salt-api uses Python `ssl`/OpenSSL. Expose the master to external services via salt-api with TLS and external auth.

## Post-quantum status

- No Salt PQC statement as of 2026-12-05. The ZeroMQ channel distributes AES keys with RSA, so recorded traffic (including pillar) becomes decryptable once RSA falls: the top harvest-now-decrypt-later item.
- TLS transports and salt-api inherit the bundled/system OpenSSL (3.5+ offers `X25519MLKEM768`); salt-ssh inherits OpenSSH (10.0 defaults to `mlkem768x25519-sha256`).
- Full inventory, configuration and verification: `references/pqc-security.md`.

## Actions

1. Keep secrets out of pillar and job arguments; fetch them on the minion at runtime from a secret manager over hybrid TLS.
2. Never expose 4505/4506 beyond a management network; tunnel over a PQ-capable channel if they cross untrusted links.
3. Use salt-ssh with OpenSSH 10+ for the most sensitive targets; consider the TCP transport with `ssl` and an OpenSSL 3.5+ build where supported.
4. Keep `rotate_aes_key` on, set `master_finger`, and verify minion fingerprints before acceptance.
5. Replace GPG-encrypted pillar for high-value secrets and rotate them.

## Verification gaps

- The security page does not name the AES mode/key length or RSA key size (checked 2026-12-05) [UNVERIFIED].
- OpenSSL version in onedir packages not fetched [UNVERIFIED].

## Sources

- https://docs.saltproject.io/salt/user-guide/en/latest/topics/security.html (fetched 2026-12-05)
- https://docs.saltproject.io/en/3007/topics/transports/ssl.html (fetched 2026-12-05)
- https://docs.saltproject.io/en/3006/topics/transports/tcp.html (located via search 2026-12-05, not fetched)
- https://www.openssh.com/releasenotes.html (embedded client runtime; fetched 2026-12-04 by an earlier agent)
