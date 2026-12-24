# Caddy Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-24. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption
> Source: https://github.com/caddyserver/certmagic/blob/master/filestorage.go
> Source: https://caddyserver.com/docs/conventions
> Source: https://caddyserver.com/docs/automatic-https

| Data | Location | Protection |
|---|---|---|
| Certificate and ACME account keys | Data directory | File mode 0600, directories 0700. **No encryption in the file storage code** |
| Local CA root and intermediate keys | `pki/authorities/local` in the data directory | Limited file permissions |
| ECH keys | `ech/configs` in the data directory | Same storage |
| Running config, with any literal secrets | `autosave.json` in the config directory | Set `persist_config off` to stop it |
| Access logs | Wherever `output` points | Mode 600; credential headers redacted; no encryption option documented |

- The docs describe no built-in KMS, HSM or key-encryption key. Encrypt the disk or volume.
- `caddy storage export` writes private keys to an archive. Encrypt that archive.
- Storage plugins may encrypt. That was not assessed.

## Transport encryption
> Source: https://caddyserver.com/docs/caddyfile/directives/tls
> Source: https://caddyserver.com/docs/caddyfile/directives/reverse_proxy
> Source: https://caddyserver.com/docs/api
> Source: https://caddyserver.com/docs/caddyfile/directives/php_fastcgi
> Source: https://caddyserver.com/docs/caddyfile/directives/log

| Channel | Default | To secure it |
|---|---|---|
| Client to Caddy | Automatic HTTPS, TLS 1.2 to 1.3. TLS 1.0 and 1.1 are not available | Add `client_auth` for mTLS |
| Caddy to backend | **Plaintext HTTP** | `https://` upstream, or `tls` with `tls_trust_pool` |
| Caddy to PHP-FPM | Plaintext; no TLS option documented | Unix socket, or a private network |
| Admin API | Plaintext, no authentication, loopback | Unix socket. Remote admin is mutual TLS, experimental |
| Metrics | Plaintext on the admin listener | Restricted internal listener, or a site with TLS |
| Log shipping with `output net` | Plain socket | Log locally and ship with an agent that supports TLS |

- `h2c` is cleartext HTTP/2. Keep it off untrusted networks.
- Upstream certificates are verified unless you set `tls_insecure_skip_verify`.

> Source: https://github.com/caddyserver/caddy/blob/v2.11.8/modules/caddytls/connpolicy.go

- When ECH keys are configured, Caddy raises a configured minimum version below TLS 1.3 to 1.3. Check clients that only support 1.2 before you enable ECH.

## Post-quantum status
> Source: https://github.com/caddyserver/caddy/blob/v2.11.7/modules/caddytls/values.go
> Source: https://caddyserver.com/docs/caddyfile/directives/tls

- **Key exchange, inbound: hybrid by default.** The default curve list is `x25519mlkem768`, `x25519`, `secp256r1`.
- A `curves` line without `x25519mlkem768` turns it off. Old hardening snippets that list only classical curves do this silently.
- Post-quantum key exchange needs TLS 1.3 and a client that supports it. Others fall back to classical.

> Source: https://github.com/caddyserver/certmagic/blob/v0.25.6/crypto.go

- **Certificates: classical.** The default key is ECDSA P-256. No ML-DSA or SLH-DSA key type exists.

> Source: https://github.com/caddyserver/caddy/blob/v2.11.7/modules/caddytls/ech.go

- **ECH: classical.** Its key encapsulation is DHKEM(X25519, HKDF-SHA256). A recorded hostname could be exposed later even though the session key is protected.

> Source: https://caddyserver.com/docs/caddyfile/directives/reverse_proxy

- **Upstream: not stated.** `tls_curves` accepts `x25519mlkem768`; set it when the backend supports it.

Check the negotiated group with OpenSSL 3.5 or later:

```bash
openssl s_client -connect example.com:443 -servername example.com </dev/null 2>/dev/null | grep 'group'
```

## Actions

1. Put the data directory on an encrypted volume that only the service user can read.
2. Keep the admin API on loopback or a unix socket.
3. Use TLS to any backend across a network you do not control.
4. Remove `curves` lines, or add `x25519mlkem768` first.
5. Move literal secrets to `{file./path}` or `{env.VAR}`.
6. Encrypt storage exports and volume backups.

## Verification gaps

- Default groups for upstream TLS: the docs say only that defaults are modern.
- Post-quantum key exchange over HTTP/3: not stated explicitly.
- FIPS mode and a post-quantum certificate roadmap: not stated in the pages read.
- The curve list was read in v2.11.7 and was identical in v2.11.8. It was not re-read in v2.11.9.

## Sources
- https://caddyserver.com/docs/api (fetched 2026-12-24)
- https://caddyserver.com/docs/automatic-https (fetched 2026-12-24)
- https://caddyserver.com/docs/conventions (fetched 2026-12-24)
- https://caddyserver.com/docs/caddyfile/directives/log (fetched 2026-12-24)
- https://caddyserver.com/docs/caddyfile/directives/php_fastcgi (fetched 2026-12-24)
- https://caddyserver.com/docs/caddyfile/directives/reverse_proxy (fetched 2026-12-24)
- https://caddyserver.com/docs/caddyfile/directives/tls (fetched 2026-12-24)
- https://github.com/caddyserver/caddy/blob/v2.11.7/modules/caddytls/values.go (fetched 2026-12-24)
- https://github.com/caddyserver/caddy/blob/v2.11.7/modules/caddytls/ech.go (fetched 2026-12-24)
- https://github.com/caddyserver/caddy/blob/v2.11.8/modules/caddytls/connpolicy.go (fetched 2026-12-24)
- https://github.com/caddyserver/certmagic/blob/master/filestorage.go (fetched 2026-12-24)
- https://github.com/caddyserver/certmagic/blob/v0.25.6/crypto.go (fetched 2026-12-24)

Fetched: 2026-12-24
