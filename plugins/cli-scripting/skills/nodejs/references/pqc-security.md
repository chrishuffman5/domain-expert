# Node.js: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation; version and API claims re-checked 2026-12-25 by running Node 20.20.2, 22.24.0, 24.24.0 and 26.15.1. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Node.js statically links its own OpenSSL in official builds. `node:tls`, `node:https`, `fetch` (Undici), and every framework on top (Express, NestJS, Fastify, AWS SDK for JavaScript v3) inherit PQC from **the OpenSSL version bundled with the Node release line**. Distro packages built with `--shared-openssl` inherit the system OpenSSL and its crypto policy instead.

## Quantum exposure inventory

| Use | Crypto | Quantum risk | Urgency |
|---|---|---|---|
| `https.createServer` / `tls.createServer` | TLS key exchange | Harvest-now-decrypt-later | High |
| Outbound `fetch`, `https.request`, DB/queue clients, AWS SDK | TLS key exchange | Harvest-now-decrypt-later | High |
| mTLS (`requestCert`, `ca`) | RSA/ECDSA certs | Forgery later | Medium |
| JWT (`jsonwebtoken`, `jose`) | RS256/ES256/EdDSA (HS256 symmetric) | Asymmetric token forgery later | Medium |
| `crypto.publicEncrypt`, ECDH key agreement in app code | RSA/ECDH | Harvest-now-decrypt-later | High if data is long-lived |
| npm package provenance / Sigstore | ECDSA | Supply-chain trust | Medium |

## Vendor PQC status

- **Node.js v22.20 (LTS) and v24.9.0** statically link and bundle **OpenSSL 3.5**, so PQ TLS (`X25519MLKEM768`) is supported and preferred by default. Source: nodejs.org v22.20.0 release notes confirm "Node.js now bundles OpenSSL 3.5.2". Current builds of all three supported lines (22.24.0, 24.24.0, 26.15.1) report OpenSSL 3.5.10.
- **Node.js 20** bundles OpenSSL 3.0.x (see `references/versions/20.md`): no ML-KEM groups. Node 20 is EOL (nodejs.org release table: EOL, last release 2026-03-24).
- **Node.js v24.7.0** added ML-KEM (`crypto.encapsulate()` / `crypto.decapsulate()`) and ML-DSA (`crypto.sign()` / `crypto.verify()`) in `node:crypto`, plus ML-KEM/ML-DSA in WebCrypto (`crypto.subtle`). Source: Node.js v24.7.0 webcrypto docs (listing).
- **Node.js 26**: 26.15.1 bundles OpenSSL 3.5.10. A default local TLS connection negotiated `X25519MLKEM768` on 24.24.0 and 26.15.1.
- **FIPS:** `--enable-fips` / `crypto.setFips(true)` requires a FIPS-validated OpenSSL provider; Node's bundled OpenSSL is not itself a validated build [UNVERIFIED].
- **JWT:** ML-DSA for JOSE/COSE is published as RFC 9964. `jose` / `jsonwebtoken` ML-DSA support not confirmed [UNVERIFIED].

## Configuration

Check what you are running:

```bash
node -p "process.versions.openssl"          # need >= 3.5.0 for X25519MLKEM768
node -p "require('tls').DEFAULT_ECDH_CURVE"  # 'auto' = OpenSSL default groups
node -p "crypto.getCurves().length"          # classical curves only; groups list is OpenSSL's
```

- Leave `ecdhCurve` unset (or `'auto'`). Never hard-code `ecdhCurve: 'X25519:P-256'` from older hardening guides: it removes the hybrid group.
- If policy requires an explicit list, put the hybrid first:

```js
https.createServer({
  key, cert,
  minVersion: 'TLSv1.3',
  ecdhCurve: 'X25519MLKEM768:X25519:P-256',
}, app).listen(443);
```

- Docker: pin `node:22` >= 22.20 or `node:24` >= 24.9; Alpine/Debian images use official builds, but distro `nodejs` packages may link system OpenSSL [UNVERIFIED per image].
- ML-KEM / ML-DSA primitives (Node 24.7+):

```js
const { generateKeyPairSync, encapsulate, decapsulate, sign, verify } = require('node:crypto');
const { publicKey, privateKey } = generateKeyPairSync('ml-kem-768');   // fails on Node 22 and 20
const { sharedKey, ciphertext } = encapsulate(publicKey);
const recovered = decapsulate(privateKey, ciphertext);
```

## Verification

```js
const socket = tls.connect({ host: 'example.com', port: 443, servername: 'example.com' }, () => {
  console.log(socket.getProtocol(), socket.getEphemeralKeyInfo()); // shows the key exchange group name
  socket.end();
});
```

On a client, 24.24.0 and 26.15.1 return `{ type: 'TLSGroup', name: 'X25519MLKEM768' }`. Node 22.24.0 returns `{}` for a hybrid group, so use `openssl s_client` there. On servers it always returns `{}`.

```bash
openssl s_client -connect localhost:443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>/dev/null | grep -i 'group\|Temp Key'
```

## Interim hardening

- Upgrade to a Node line bundling OpenSSL 3.5+; it is the single most effective step.
- When stuck on Node 20 or a `--shared-openssl` build with older OpenSSL, terminate TLS at a PQC-capable proxy.
- `minVersion: 'TLSv1.3'` for internal services.
- JWT: short-lived access tokens, asymmetric keys in KMS, JWKS rotation. HS256 with 256-bit random secrets is quantum-acceptable for single-party use.

## Gaps and roadmap

- ML-DSA certificates for TLS depend on OpenSSL 3.5+ support and peer acceptance; not usable on public WebPKI.
- No Node-specific PQ roadmap beyond OpenSSL upgrades found.

## Sources

- https://r2.nodejs.org/download/release/v24.7.0/docs/api/webcrypto.html (fetched 2026-12-04, search listing only)
- https://nodejs.org/api/webcrypto.md (fetched 2026-12-04, search listing only)
- https://openssl-library.org/news/openssl-3.5-notes (fetched 2026-12-04, search listing only)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05)
- https://nodejs.org/en/about/previous-releases (fetched 2026-12-05)
- https://datatracker.ietf.org/doc/rfc9964/ (fetched 2026-12-04)
