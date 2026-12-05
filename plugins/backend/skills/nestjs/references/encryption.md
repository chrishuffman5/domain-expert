# NestJS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (docs.nestjs.com, nodejs.org TLS API). Documentation baseline, not a runtime audit: verify against the running Node version (`process.versions.openssl`).

Read this for: encryption/hashing guidance in Nest, secrets handling, `httpsOptions` TLS, PQ status inherited from Node.js.

## Storage encryption

- **Nest adds no encryption layer**: the docs point to Node's built-in `crypto` module "to avoid introducing unnecessary abstractions". Their example uses `aes-256-ctr` with a scrypt-derived 32-byte key. CTR is unauthenticated: for real data prefer an AEAD (`aes-256-gcm`) and store IV + auth tag with the ciphertext.
- **Passwords:** the docs recommend `PasswordHasher` from `@nestjs/authentication` (scrypt from `node:crypto`, OWASP parameters N=2^17, r=8, p=1; parameters and random salt stored with the hash). argon2 and bcrypt packages also work; bcrypt reads only the first 72 bytes.
- **Secrets/config:** `@nestjs/config` reads env/.env files in plaintext; it does not encrypt. Keep secrets in a secret manager or orchestrator secrets, never committed `.env` files.
- **Sessions/cookies:** Express (`express-session`, `cookie-parser`) or Fastify plugins handle sessions; signed cookies are readable by the client. See the backend `express` skill for session-store details.
- At-rest encryption of databases, caches (Redis) and queues is the datastore's job (see the database and messaging plugin skills).

## Transport encryption

- `NestFactory.create(AppModule, { httpsOptions })` passes options straight to Node `https`/`tls` (Express adapter) or to Fastify's HTTPS server: Node's bundled OpenSSL does the TLS.
- Node enables ECDHE forward secrecy by default; `ecdhCurve` customizes TLS 1.2 curves and TLS 1.3 groups. `tlsSocket.getEphemeralKeyInfo()` reports the negotiated group (`type: 'TLSGroup'`).
- Microservice transports (TCP, gRPC, Redis, NATS, Kafka, RabbitMQ) each take their own TLS options; configure TLS + verification per transport explicitly (per-transport defaults not re-checked).
- Behind a reverse proxy/LB that terminates TLS, set the adapter's trust-proxy option so `req.secure` and secure cookies behave.

## Post-quantum status

- NestJS has no PQC features. Node v22.20+ (LTS) and v24.9.0+ bundle OpenSSL 3.5, which offers hybrid `X25519MLKEM768` by default.
- A classical-only `ecdhCurve` in `httpsOptions` removes the hybrid; leave it unset or include `X25519MLKEM768`.
- Symmetric crypto (AES-256, scrypt hashes, HMAC cookie signing) is not materially weakened. Exposed: TLS key exchange and RS256/ES256 JWTs (`@nestjs/jwt`); ML-DSA JOSE (RFC 9964) support unconfirmed.
- Node runtime details: the cli-scripting `nodejs` skill (`references/pqc-security.md`).

## Actions

1. Run Node 22.20+/24.9+ (OpenSSL 3.5) or terminate TLS at an OpenSSL 3.5+ proxy; verify the negotiated group.
2. Never pin a classical-only `ecdhCurve`; set TLS 1.3 minimum where clients allow.
3. Use `PasswordHasher` (scrypt) or argon2 for passwords; use AES-GCM, not CTR, for data encryption.
4. Enable TLS with verification on every microservice transport and database/Redis connection.
5. Keep secrets out of `.env` in images; short-lived, rotated JWT signing keys.

## Verification gaps

- `tls.DEFAULT_ECDH_CURVE` and `tls.DEFAULT_MIN_VERSION` values not in the nodejs.org page portion read on 2026-12-05.
- Per-transport TLS defaults for Nest microservices not re-fetched this pass.
- Node 22.20/24.9 OpenSSL 3.5 bundling is a repo-verified fact; nodejs.org release notes not re-fetched this pass.

## Sources

- https://docs.nestjs.com/security/encryption-and-hashing (fetched 2026-12-05)
- https://nodejs.org/api/tls.html (fetched 2026-12-05, partial)
